import { jlptSectionRepository } from '../src/modules/jlpt/jlpt-section.repository.js';
import { lessonRepository } from '../src/modules/lessons/lesson.repository.js';
import { database } from '../src/shared/db/database.js';
import {
  jlptExams, jlptQuestionGroups, jlptQuestions, LESSON_LINKS, lessons, lessonVideos,
} from '../src/shared/db/tables.js';
import { unitOfWork } from '../src/shared/db/unit-of-work.js';

/**
 * Đọc và ghi nội dung cho các script nhập liệu. Script cần cả bảng một lúc, không lọc quyền
 * và không phân trang, nên không đi qua repository của app trừ khi khớp sẵn.
 *
 * Một "store" có `create(doc)` và `updateById({ id, set })`, là thứ `applyPlan` cần; các
 * repository của Kanji, ngữ pháp và bài tập đã có đúng hai hàm đó.
 */

/** Mọi bản ghi khớp [where], cũ trước; [fields] giới hạn các trường cần đọc. */
export const readAll = async (table, { where = {}, fields, session } = {}) => {
  const rows = await database.on(session)(table.name).where(table.matching(where)).select(table.columns(fields)).orderBy('id');
  return rows.map(table.fromRow);
};

export const countAll = async (table, where = {}) => {
  const [{ total }] = await database.on()(table.name).where(table.matching(where)).count({ total: '*' });
  return total;
};

/** Mọi bài học theo thứ tự giáo trình, kèm mã từ vựng, ngữ pháp, Kanji theo thứ tự trong bài. */
export const readLessons = async () => lessonRepository.findMany({ filter: {}, skip: 0, limit: await countAll(lessons) });

/** Store của một bảng không có bảng con. */
export const tableStore = (table) => ({
  create: (doc) => database.on()(table.name).insert(table.newRow(doc)),
  updateById: ({ id, set }) => database.on()(table.name).where({ id }).update(table.changes(set)),
});

/** Ghi lại toàn bộ nội dung một loại của bài học, theo đúng thứ tự [ids]. */
export const saveLessonLinks = ({ kind, lessonId, ids }) => {
  const { table, column } = LESSON_LINKS[kind];
  return unitOfWork.run(async ({ session }) => {
    await session(table).where({ lesson_id: lessonId }).delete();
    const rows = [...new Set(ids)].map((id, position) => ({ lesson_id: lessonId, [column]: id, position }));
    if (rows.length > 0) await session(table).insert(rows);
  });
};

/** Thay cả bộ video của một bài. */
export const saveLessonVideos = ({ lessonId, videos }) =>
  unitOfWork.run(async ({ session }) => {
    await session(lessonVideos.name).where({ lesson_id: lessonId }).delete();
    const rows = videos.map((video, position) => lessonVideos.newRow({ ...video, lesson: lessonId, position }));
    if (rows.length > 0) await session(lessonVideos.name).insert(rows);
  });

// -------------------------------------------------------------------- đề JLPT

const FLAT_SECTIONS = ['moji_goi', 'bunpou'];
const GROUPED_SECTIONS = ['dokkai', 'choukai'];

/** Bốn phương án; câu nghe 問題3–4 của N5/N4 và 即時応答 chỉ có ba. Cột JSON không tự chặn được. */
const checkedQuestion = (question, section) => {
  const count = question.choices.length;
  if (count !== 3 && count !== 4) throw new Error(`Câu "${question.question_text}" (${section}) cần 3 hoặc 4 phương án, đang có ${count}.`);
  return question;
};

const writeSections = async (examId, sections, session) => {
  await session(jlptQuestions.name).where({ exam_id: examId }).delete();
  await session(jlptQuestionGroups.name).where({ exam_id: examId }).delete();

  const questions = [];
  const groups = [];
  for (const section of FLAT_SECTIONS) {
    (sections[section] ?? []).forEach((question, position) => questions.push({ ...question, section, position }));
  }
  for (const section of GROUPED_SECTIONS) {
    let position = 0;
    (sections[section] ?? []).forEach(({ questions: own, ...group }, order) => {
      const row = jlptQuestionGroups.newRow({ ...group, exam: examId, section, position: order });
      groups.push(row);
      for (const question of own) questions.push({ ...question, group: row.id, section, position: position++ });
    });
  }
  if (groups.length > 0) await session(jlptQuestionGroups.name).insert(groups);
  if (questions.length > 0) {
    await session(jlptQuestions.name)
      .insert(questions.map((question) => jlptQuestions.newRow({ ...checkedQuestion(question, question.section), exam: examId })));
  }
};

/** Đề JLPT: một dòng đề, các nhóm (đoạn đọc, đoạn nghe) và các câu hỏi. */
export const jlptStore = {
  create: ({ sections, ...exam }) => unitOfWork.run(async ({ session }) => {
    const row = jlptExams.newRow(exam);
    await session(jlptExams.name).insert(row);
    await writeSections(row.id, sections, session);
  }),

  updateById: ({ id, set: { sections, ...exam } }) => unitOfWork.run(async ({ session }) => {
    await session(jlptExams.name).where({ id }).update(jlptExams.changes(exam));
    if (sections) await writeSections(id, sections, session);
  }),
};

/** Các đề có tên trong [titles], kèm đủ bốn phần thi. */
export const readExams = async (titles) => {
  const exams = await readAll(jlptExams, { where: { title: titles } });
  const sections = await jlptSectionRepository.findByExams(exams.map((exam) => exam._id));
  return exams.map((exam) => ({ ...exam, sections: sections.get(exam._id) }));
};
