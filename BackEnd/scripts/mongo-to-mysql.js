import * as tables from '../src/shared/db/tables.js';

/**
 * Đổi các bản ghi MongoDB cũ thành dòng của 38 bảng MySQL. Hàm thuần: không đọc, không ghi
 * CSDL nào, nên test được. `migrate-from-mongo.js` lo phần kết nối.
 */

/** ObjectId thành chuỗi ở mọi độ sâu; giữ nguyên Date. */
const plain = (value) => {
  if (Array.isArray(value)) return value.map(plain);
  if (value === null || typeof value !== 'object' || value instanceof Date) return value;
  if (typeof value.toHexString === 'function') return value.toHexString();
  return Object.fromEntries(Object.entries(value).map(([key, inner]) => [key, plain(inner)]));
};

const createdAtOf = (id) => new Date(Number.parseInt(id.slice(0, 8), 16) * 1000);

/** Chỉ lấy trường mà bảng có; `null` cũng bỏ để cột dùng giá trị mặc định của lược đồ. */
const pick = (table, doc) => {
  const picked = {};
  for (const [field, value] of Object.entries(doc)) {
    if (value !== null && value !== undefined && table.has(field)) picked[field] = value;
  }
  return picked;
};

const SRS_FIELD = Object.freeze({ Vocabulary: 'vocabulary', Kanji: 'kanji', ExerciseQuestion: 'question' });
const FLAT_SECTIONS = ['moji_goi', 'bunpou'];
const GROUPED_SECTIONS = ['dokkai', 'choukai'];

/**
 * [source] là `{ tên collection: [bản ghi] }`. Trả `rows` theo tên bảng, đúng thứ tự phải
 * ghi (bảng cha trước), và `skipped` là những gì cố ý bỏ, kèm lý do.
 */
export const convert = (source, now = new Date()) => {
  const rows = new Map();
  const skipped = [];
  const docsOf = (name) => (source[name] ?? []).map(plain);

  const push = (name, row) => {
    if (!rows.has(name)) rows.set(name, []);
    rows.get(name).push(row);
  };
  const add = (table, doc) => {
    const created = doc.createdAt ?? (doc._id && createdAtOf(doc._id)) ?? now;
    const dated = table.has('createdAt') ? { createdAt: created, updatedAt: doc.updatedAt ?? created } : {};
    const row = table.newRow({ ...pick(table, doc), ...dated }, created);
    push(table.name, row);
    return row.id;
  };
  const skip = (what, why) => skipped.push(`${what}: ${why}`);

  // ----------------------------------------------------------------- tài khoản
  const userIds = new Set();
  for (const user of docsOf('users')) {
    userIds.add(add(tables.users, { ...user, ...user.settings, createdAt: user.NgayTao ?? user.createdAt }));
  }
  const ownedBy = (docs, name, field) => docs.filter((doc) => {
    if (userIds.has(doc[field])) return true;
    skip(`${name} ${doc._id}`, 'người dùng không còn');
    return false;
  });

  for (const session of ownedBy(docsOf('authsessions'), 'authsessions', 'user')) {
    if (session.expires_at > now) add(tables.authSessions, session);
    else skip(`authsessions ${session._id}`, 'phiên đã hết hạn');
  }

  // -------------------------------------------------------------- nội dung học
  const lessons = docsOf('lessons');
  const ids = {};
  for (const lesson of lessons) {
    add(tables.lessons, lesson);
    (lesson.videos ?? []).forEach((video, position) => add(tables.lessonVideos, { ...video, lesson: lesson._id, position }));
  }
  for (const [kind, table, name] of [
    ['vocabulary', tables.vocabularies, 'vocabularies'],
    ['kanji', tables.kanjis, 'kanjis'],
    ['grammar', tables.grammars, 'grammars'],
  ]) {
    ids[kind] = new Set(docsOf(name).map((doc) => add(table, doc)));
    const link = tables.LESSON_LINKS[kind];
    for (const lesson of lessons) {
      [...new Set(lesson[name] ?? [])].forEach((id, position) => {
        if (ids[kind].has(id)) push(link.table, { lesson_id: lesson._id, [link.column]: id, position });
        else skip(`lessons ${lesson._id}`, `${name} ${id} không còn`);
      });
    }
  }
  for (const grammar of docsOf('grammars')) {
    for (const related of new Set(grammar.related_grammar ?? [])) {
      if (ids.grammar.has(related)) push('grammar_relations', { grammar_id: grammar._id, related_id: related });
      else skip(`grammars ${grammar._id}`, `ngữ pháp liên quan ${related} không còn`);
    }
  }
  for (const item of docsOf('news')) add(tables.news, item);

  // ---------------------------------------------------------- bài tập và đề thi
  const questionIds = new Set();
  const answerIds = new Set();
  for (const exercise of docsOf('exercises')) {
    add(tables.exercises, exercise);
    (exercise.questions ?? []).forEach((question, position) => {
      questionIds.add(add(tables.exerciseQuestions, { ...question, exercise: exercise._id, position }));
      question.answers.forEach((answer, order) => {
        answerIds.add(add(tables.exerciseAnswers, { ...answer, question: question._id, position: order }));
      });
    });
  }
  for (const exam of docsOf('jlpts')) {
    add(tables.jlptExams, exam);
    for (const section of FLAT_SECTIONS) {
      (exam.sections?.[section] ?? []).forEach((question, position) => {
        add(tables.jlptQuestions, { ...question, exam: exam._id, section, position });
      });
    }
    for (const section of GROUPED_SECTIONS) {
      let position = 0;
      (exam.sections?.[section] ?? []).forEach((group, order) => {
        const groupId = add(tables.jlptQuestionGroups, { ...group, exam: exam._id, section, position: order });
        for (const question of group.questions ?? []) {
          add(tables.jlptQuestions, { ...question, exam: exam._id, group: groupId, section, position });
          position += 1;
        }
      });
    }
  }

  // --------------------------------------------------------- tiến độ và kết quả
  for (const card of ownedBy(docsOf('srsprogresses'), 'srsprogresses', 'user')) {
    add(tables.srsCards, { ...card, [SRS_FIELD[card.item_type]]: card.item_id });
  }
  for (const progress of ownedBy(docsOf('lessonprogresses'), 'lessonprogresses', 'user')) {
    add(tables.lessonProgress, progress);
    for (const kind of ['vocabulary', 'grammar', 'kanji']) {
      for (const id of new Set(progress[`learned_${kind}_ids`] ?? [])) {
        if (ids[kind].has(id)) add(tables.lessonProgressItems, { progress: progress._id, [kind]: id });
        else skip(`lessonprogresses ${progress._id}`, `${kind} ${id} không còn`);
      }
    }
  }
  for (const result of ownedBy(docsOf('exerciseresults'), 'exerciseresults', 'user_id')) {
    add(tables.exerciseResults, { ...result, completed_at: result.completed_at ?? result.createdAt });
    (result.user_answers ?? []).forEach((answer, position) => {
      if (!questionIds.has(answer.question_id)) skip(`exerciseresults ${result._id}`, 'câu hỏi đã xoá, giữ điểm và bỏ liên kết');
      add(tables.exerciseResultAnswers, {
        result: result._id,
        position,
        is_correct: answer.is_correct,
        question_id: questionIds.has(answer.question_id) ? answer.question_id : null,
        answer_id: answerIds.has(answer.answer_id) ? answer.answer_id : null,
        correct_answer_id: answerIds.has(answer.correct_answer_id) ? answer.correct_answer_id : null,
      });
    });
  }
  for (const result of ownedBy(docsOf('learninghistories'), 'learninghistories', 'user')) {
    add(tables.jlptResults, { ...result, ...result.section_scores, taken_at: result.taken_at ?? result.createdAt });
  }

  // ------------------------------------------- hoạt động và tiện ích người học
  for (const item of docsOf('achievements')) add(tables.achievements, item);
  for (const [name, table, owner] of [
    ['listeningresults', tables.listeningResults, 'user_id'],
    ['activityevents', tables.activityEvents, 'user'],
    ['userstreaks', tables.userStreaks, 'user'],
    ['streakdays', tables.streakDays, 'user'],
    ['streaksettings', tables.streakSettings, 'user'],
    ['userachievements', tables.userAchievements, 'user'],
    ['learninggoals', tables.learningGoals, 'user'],
    ['notebooks', tables.notebooks, 'user_id'],
    ['notifications', tables.notifications, 'recipient'],
    ['reports', tables.reports, 'user_id'],
    ['transactions', tables.transactions, 'user'],
  ]) {
    for (const doc of ownedBy(docsOf(name), name, owner)) add(table, doc);
  }

  const decks = ownedBy(docsOf('flashcarddecks'), 'flashcarddecks', 'user');
  for (const deck of parentsFirst(decks)) {
    add(tables.flashcardDecks, { ...deck, created_at: deck.created_at ?? createdAtOf(deck._id), updated_at: deck.updated_at ?? createdAtOf(deck._id) });
    for (const card of deck.cards ?? []) add(tables.flashcards, { ...card, deck: deck._id, created_at: card.created_at ?? createdAtOf(card._id) });
  }

  return { rows: new Map(WRITE_ORDER.filter((name) => rows.has(name)).map((name) => [name, rows.get(name)])), skipped };
};

/** Bảng nối chỉ trỏ tới nội dung nên ghi sau cùng. */
const WRITE_ORDER = [...tables.TABLES.map((table) => table.name), ...tables.LINK_TABLES];

/** Khoá ngoại `parent_id` đòi bộ thẻ cha có mặt trước bộ con. */
const parentsFirst = (decks) => {
  const byId = new Map(decks.map((deck) => [deck._id, deck]));
  const ordered = new Set();
  const visit = (deck) => {
    if (!deck || ordered.has(deck)) return;
    visit(byId.get(deck.parent));
    ordered.add(deck);
  };
  decks.forEach(visit);
  return [...ordered];
};

/** Các collection cần đọc. Ba collection cũ không còn dùng thì không có tên ở đây. */
export const COLLECTIONS = Object.freeze([
  'users', 'authsessions', 'lessons', 'vocabularies', 'kanjis', 'grammars', 'news', 'exercises', 'jlpts',
  'srsprogresses', 'lessonprogresses', 'exerciseresults', 'learninghistories', 'listeningresults',
  'activityevents', 'userstreaks', 'streakdays', 'streaksettings', 'achievements', 'userachievements',
  'learninggoals', 'flashcarddecks', 'notebooks', 'notifications', 'reports', 'transactions',
]);
