import { database } from '../../shared/db/database.js';
import {
  grammars, kanjis, LESSON_LINKS, lessonProgress, lessonProgressItems, lessons, vocabularies,
} from '../../shared/db/tables.js';

/** Ba loại mục trong một bài, và tên các trường của từng loại trong tiến độ trả ra ngoài. */
const ITEM_KINDS = Object.freeze({
  vocabulary: { learned: 'learned_vocabulary_ids', completed: 'completed_vocabularies', total: 'total_vocabularies' },
  grammar: { learned: 'learned_grammar_ids', completed: 'completed_grammars', total: 'total_grammars' },
  kanji: { learned: 'learned_kanji_ids', completed: 'completed_kanjis', total: 'total_kanjis' },
});
const KINDS = Object.entries(ITEM_KINDS);

const totalFields = (totals) => ({
  total_vocabularies: totals.vocabularies,
  total_grammars: totals.grammars,
  total_kanjis: totals.kanjis,
});

/** Số đã học không lưu riêng mà đếm từ các mục, nên không bao giờ lệch với danh sách mục. */
const withItems = (progress, items = []) => {
  const result = { ...progress };
  for (const [kind, { learned, completed }] of KINDS) {
    result[learned] = items.filter((item) => item[kind]).map((item) => item[kind]);
    result[completed] = result[learned].length;
  }
  return result;
};

const hasLearnedAll = (progress) => KINDS.every(([, { completed, total }]) => progress[completed] === progress[total]);

/** Mọi truy vấn MySQL của domain tiến độ bài học. */
export const createLessonProgressRepository = ({ db = database } = {}) => {
  const rowsOf = (session) => db.on(session)(lessonProgress.name);

  const itemsOf = async (progressIds, session) => {
    const rows = await db.on(session)(lessonProgressItems.name).whereIn('progress_id', progressIds).orderBy('id');
    return Map.groupBy(rows.map(lessonProgressItems.fromRow), (item) => item.progress);
  };

  /** [lock] giữ dòng tới hết giao dịch: hai thiết bị cùng đánh dấu thì bên sau đọc được mục bên trước vừa ghi. */
  const read = async ({ userId, lessonId, session, lock = false }) => {
    const query = rowsOf(session).where({ user_id: userId, lesson_id: lessonId }).first();
    const progress = lessonProgress.fromRow(await (lock ? query.forUpdate() : query));
    return progress && withItems(progress, (await itemsOf([progress._id], session)).get(progress._id));
  };

  /** Tạo tiến độ nếu chưa có, còn có rồi thì cập nhật tổng số mục theo nội dung hiện tại của bài. */
  const touch = async ({ userId, lessonId, totals, at, session }) => {
    const row = lessonProgress.newRow({ user: userId, lesson: lessonId, ...totalFields(totals), last_studied_at: at });
    await rowsOf(session).insert(row).onConflict(['user_id', 'lesson_id'])
      .merge(['total_vocabularies', 'total_grammars', 'total_kanjis', 'last_studied_at', 'updated_at']);
    return row.id;
  };

  const addItems = async (progressId, items, session) => {
    if (items.length === 0) return;
    await db.on(session)(lessonProgressItems.name)
      .insert(items.map((item) => lessonProgressItems.newRow({ ...item, progress: progressId })));
  };

  const update = (progressId, set, session) => rowsOf(session).where({ id: progressId }).update(lessonProgress.changes(set));

  /**
   * Nội dung của bài: đọc từ bảng nối; bài chưa có dòng nối nào thì lấy các mục có khoá ngoại
   * trỏ về bài. Không có nhánh sau thì bài có nội dung thật vẫn nhận tổng bằng 0 và tiến độ
   * luôn hiển thị 0%.
   */
  const contentIds = async ({ table, column }, items, ownerField, lessonId, filter = {}) => {
    const linked = await db.on()(table).where({ lesson_id: lessonId }).orderBy('position').pluck(column);
    const content = linked.length > 0 ? { _id: linked } : { [ownerField]: lessonId };
    const ids = await db.on()(items.name).where(items.matching({ ...content, ...filter })).orderBy('id').pluck('id');
    if (linked.length === 0) return ids;
    const usable = new Set(ids);
    return linked.filter((id) => usable.has(id));
  };

  return {
    findProgress: ({ userId, lessonId }) => read({ userId, lessonId }),

    async findAllProgress(userId) {
      const rows = await rowsOf()
        .join(lessons.name, lessons.column('_id'), lessonProgress.column('lesson'))
        .select([...lessonProgress.columns(), ...lessons.refColumns('lesson', ['title', 'level', 'order'])])
        .where(lessonProgress.matching({ user: userId }))
        .orderBy([
          { column: lessonProgress.column('last_studied_at'), order: 'desc' },
          { column: lessonProgress.column('_id'), order: 'desc' },
        ]);
      const items = await itemsOf(rows.map((row) => row.id));
      return rows.map((row) => ({
        ...withItems(lessonProgress.fromRow(row), items.get(row.id)),
        lesson: lessons.refFrom(row, 'lesson'),
      }));
    },

    /**
     * ID nội dung thật của bài học; `null` khi bài không tồn tại. Ngữ pháp đã xoá mềm không
     * tính: người học không mở được nó nữa nên bài sẽ không bao giờ đủ.
     */
    async findLessonContent(lessonId) {
      if (!(await db.on()(lessons.name).where({ id: lessonId }).first('id'))) return null;
      const [vocabularyIds, grammarIds, kanjiIds] = await Promise.all([
        contentIds(LESSON_LINKS.vocabulary, vocabularies, 'lesson', lessonId),
        contentIds(LESSON_LINKS.grammar, grammars, 'lesson_id', lessonId, { is_active: true }),
        contentIds(LESSON_LINKS.kanji, kanjis, 'lessonId', lessonId),
      ]);
      return { vocabularyIds, grammarIds, kanjiIds };
    },

    async startProgress({ userId, lessonId, totals, at }) {
      const newId = await touch({ userId, lessonId, totals, at });
      const progress = await read({ userId, lessonId });
      return { progress, created: progress._id === newId };
    },

    /** Gọi trong giao dịch. Đủ mọi mục là bài hoàn thành; bỏ đánh dấu một mục thì bài lại dở dang. */
    async applyItemLearned({ userId, lessonId, totals, itemType, itemId, learned, at, session }) {
      await touch({ userId, lessonId, totals, at, session });
      const before = await read({ userId, lessonId, session, lock: true });

      if (!learned) {
        await db.on(session)(lessonProgressItems.name)
          .where(lessonProgressItems.matching({ progress: before._id, [itemType]: itemId })).delete();
        await update(before._id, { is_completed: false, completed_at: null }, session);
        return read({ userId, lessonId, session });
      }

      if (!before[ITEM_KINDS[itemType].learned].includes(itemId)) {
        await addItems(before._id, [{ [itemType]: itemId }], session);
      }
      const after = await read({ userId, lessonId, session });
      if (after.is_completed || !hasLearnedAll(after)) return after;

      // Học nốt mục cuối cùng cũng là một lần hoàn thành bài. Ghi 'pending' ngay trong lệnh này
      // để nếu request chết trước khi cộng XP thì lần sau còn biết thưởng chưa được ghi nhận.
      const completion = {
        is_completed: true,
        completed_at: at,
        completion_reward_state: after.completion_reward_state ?? 'pending',
      };
      await update(after._id, completion, session);
      return { ...after, ...completion };
    },

    /**
     * Ghi trạng thái hoàn thành toàn bài một cách nhất quán: mục đã học, tổng số và trạng
     * thái được đặt cùng lúc từ nội dung thật của bài.
     */
    async saveCompletion({ userId, lessonId, content, completedAt, lastStudiedAt, rewardState, session }) {
      const progress = await read({ userId, lessonId, session, lock: true });
      if (!progress) return null;

      await db.on(session)(lessonProgressItems.name).where({ progress_id: progress._id }).delete();
      await addItems(progress._id, [
        ...content.vocabularyIds.map((vocabulary) => ({ vocabulary })),
        ...content.grammarIds.map((grammar) => ({ grammar })),
        ...content.kanjiIds.map((kanji) => ({ kanji })),
      ], session);
      await update(progress._id, {
        ...totalFields({
          vocabularies: content.vocabularyIds.length,
          grammars: content.grammarIds.length,
          kanjis: content.kanjiIds.length,
        }),
        is_completed: true,
        completed_at: completedAt,
        last_studied_at: lastStudiedAt,
        completion_reward_state: rewardState,
      }, session);
      return read({ userId, lessonId, session });
    },

    async markCompletionRewardGranted({ userId, lessonId, session }) {
      await rowsOf(session).where({ user_id: userId, lesson_id: lessonId })
        .update(lessonProgress.changes({ completion_reward_state: 'granted' }));
    },

    deleteProgress({ userId, lessonId }) {
      return rowsOf().where({ user_id: userId, lesson_id: lessonId }).delete();
    },
  };
};

export const lessonProgressRepository = createLessonProgressRepository();

export default lessonProgressRepository;
