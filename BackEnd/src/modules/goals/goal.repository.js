import { database } from '../../shared/db/database.js';
import { kanjis, learningGoals, LESSON_LINKS, lessons } from '../../shared/db/tables.js';

/**
 * Mọi truy vấn MySQL của mục tiêu học tập. Thao tác trên một mục tiêu luôn kèm `user` trong
 * điều kiện, nên không bao giờ chạm mục tiêu của người khác.
 *
 * Ghi hoàn thành và sửa số cần đạt có thể chạy song song (một hoạt động học và một request
 * sửa), nên điều kiện đúng/sai nằm **trong** lệnh ghi — kiểm tra ở service rồi mới ghi là đã
 * quá muộn.
 */
export const createGoalRepository = ({ db = database } = {}) => {
  const goals = (session) => db.on(session)(learningGoals.name);
  const findOwned = async ({ id, userId }) =>
    learningGoals.fromRow(await goals().where({ id, user_id: userId }).first());

  return {
    async findByUser(userId) {
      const rows = await goals().where({ user_id: userId })
        .orderBy([{ column: 'created_at', order: 'desc' }, { column: 'id', order: 'desc' }]);
      return rows.map(learningGoals.fromRow);
    },

    /** Mục tiêu chưa hoàn thành — đọc trong giao dịch của hoạt động học. */
    async findIncomplete({ userId, session }) {
      return (await goals(session).where({ user_id: userId }).whereNull('completed_at').orderBy('id')).map(learningGoals.fromRow);
    },

    findOwned,

    async create(doc) {
      const row = learningGoals.newRow(doc);
      await goals().insert(row);
      return findOwned({ id: row.id, userId: row.user_id });
    },

    /** [onlyIfIncomplete]: chỉ khớp khi chưa hoàn thành (dùng khi đổi số cần đạt). */
    async updateOwned({ id, userId, set, onlyIfIncomplete = false }) {
      const query = goals().where({ id, user_id: userId });
      if (onlyIfIncomplete) query.whereNull('completed_at');
      return (await query.update(learningGoals.changes(set))) ? findOwned({ id, userId }) : null;
    },

    /**
     * Ghi thời điểm hoàn thành lần đầu. Chỉ khớp khi chưa hoàn thành **và** số cần đạt vẫn là
     * [target] vừa đọc — bị sửa giữa chừng thì không ghi. `true` khi đã ghi.
     */
    async markCompleted({ id, userId, target, at, session }) {
      const won = await goals(session).where({ id, user_id: userId, target }).whereNull('completed_at')
        .update(learningGoals.changes({ completed_at: at }));
      return won === 1;
    },

    deleteOwned({ id, userId }) {
      return goals().where({ id, user_id: userId }).delete();
    },

    /**
     * Nội dung hiện có để đạt mục tiêu: tổng số bài, và số chữ Kanji khác nhau thuộc bài học
     * (qua bảng nối, hoặc khoá ngoại trên chính chữ đó) — Kanji chỉ tính là đã học khi bấm
     * "Đã nhớ" trong bài.
     */
    async countAvailable() {
      const { table, column } = LESSON_LINKS.kanji;
      const linked = db.on()(table).select(column);
      const [[{ total: lessonCount }], [{ total: kanjiCount }]] = await Promise.all([
        db.on()(lessons.name).count({ total: '*' }),
        db.on()(kanjis.name).whereNotNull('lesson_id').orWhereIn('id', linked).count({ total: '*' }),
      ]);
      return { lessons: lessonCount, kanji: kanjiCount };
    },
  };
};

export const goalRepository = createGoalRepository();
