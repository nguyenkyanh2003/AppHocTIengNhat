import { database } from '../../shared/db/database.js';
import {
  achievements, exerciseResults, exercises, lessonProgress, lessonProgressItems, srsCards, userAchievements,
} from '../../shared/db/tables.js';

/**
 * Truy cập dữ liệu huy hiệu, và các phép **đếm chỉ đọc** mà tiêu chí huy hiệu cần (từ đã
 * học, bài đã hoàn thành, bài tập đã nộp).
 *
 * Mọi hàm dùng trong cổng ghi hoạt động nhận `session`: huy hiệu được xét trong cùng giao
 * dịch với hoạt động vừa ghi, nên phép đếm phải thấy cả bản ghi chưa chốt của chính giao
 * dịch đó.
 */

/** Loại bài tập kiểm tra mẫu câu; bài "Hội thoại" của mỗi bài học thuộc loại `Tổng hợp`. */
const PATTERN_EXERCISE_TYPES = Object.freeze(['Ngữ pháp', 'Tổng hợp']);

/** Nhóm sắp theo tên nhóm; ENUM thì mặc định sắp theo thứ tự khai báo nên phải đổi sang chữ. */
const BY_CATEGORY = 'CAST(?? AS CHAR)';

export const createAchievementRepository = ({ db = database } = {}) => {
  const definitions = (session) => db.on(session)(achievements.name);

  const inOrder = async (query) =>
    (await query.orderByRaw(BY_CATEGORY, ['category']).orderBy(['requirement_value', 'id'])).map(achievements.fromRow);

  const countOf = async (query) => {
    const [{ total }] = await query.count({ total: '*' });
    return total;
  };

  const findById = async (id) => achievements.fromRow(await definitions().where({ id }).first());

  /**
   * Một mục "đã học" = có thẻ ôn **hoặc** đã bấm "Đã nhớ" trong một bài, mỗi mục tính một
   * lần. Từ vựng và Kanji dùng chung định nghĩa này, để dashboard không đặt "43 từ đã học"
   * cạnh "0 Kanji" chỉ vì hai con số đếm theo hai cách.
   */
  const countLearned = async ({ userId, itemField, session }) => {
    const query = db.on(session);
    const inReview = query(srsCards.name)
      .select({ item: srsCards.column(itemField) })
      .where(srsCards.matching({ user: userId }))
      .whereNotNull(srsCards.column(itemField));
    const inLessons = query(lessonProgressItems.name)
      .join(lessonProgress.name, lessonProgress.column('_id'), lessonProgressItems.column('progress'))
      .select({ item: lessonProgressItems.column(itemField) })
      .where(lessonProgress.matching({ user: userId }))
      .whereNotNull(lessonProgressItems.column(itemField));
    return countOf(query.from(inReview.union(inLessons).as('learned')));
  };

  return {
    findActive({ session } = {}) {
      return inOrder(definitions(session).where({ is_active: true }));
    },

    findAll() {
      return inOrder(definitions());
    },

    findActiveByCategory(category) {
      return inOrder(definitions().where({ category, is_active: true }));
    },

    /** Huy hiệu của user kèm định nghĩa. */
    async findUserAchievements({ userId, achievementIds }) {
      const rows = await db.on()(userAchievements.name)
        .join(achievements.name, achievements.column('_id'), userAchievements.column('achievement'))
        .select([...userAchievements.columns(), ...achievements.refColumns('achievement')])
        .where(userAchievements.matching({ user: userId, achievement: achievementIds }))
        .orderBy([
          { column: userAchievements.column('is_completed'), order: 'desc' },
          { column: userAchievements.column('earned_at'), order: 'desc' },
          userAchievements.column('_id'),
        ]);
      return rows.map((row) => ({ ...userAchievements.fromRow(row), achievement: achievements.refFrom(row, 'achievement') }));
    },

    async findCompletedAchievementIds({ userId, session }) {
      return new Set(await db.on(session)(userAchievements.name).where({ user_id: userId, is_completed: true }).pluck('achievement_id'));
    },

    /** Ghi huy hiệu đã đạt; user chưa từng có dòng tiến độ nào cho nó thì thêm. */
    async markCompleted({ userId, achievementId, progress, earnedAt, session }) {
      const row = userAchievements.newRow({
        user: userId, achievement: achievementId, is_completed: true, progress, earned_at: earnedAt,
      });
      await db.on(session)(userAchievements.name).insert(row).onConflict(['user_id', 'achievement_id'])
        .merge(['is_completed', 'progress', 'earned_at', 'updated_at']);
    },

    /** Từ đã học: có thẻ ôn hoặc đã nhớ trong bài. Chỉ đếm thẻ ôn thì học theo bài không bao giờ làm tăng số này. */
    countLearnedVocabulary: ({ userId, session }) => countLearned({ userId, itemField: 'vocabulary', session }),

    /** Kanji đã học: cùng định nghĩa với từ vựng. */
    countLearnedKanji: ({ userId, session }) => countLearned({ userId, itemField: 'kanji', session }),

    /** Số bài tập mẫu câu đã đạt, mỗi bài tính một lần dù làm lại bao nhiêu lần. */
    async countPassedPatternExercises({ userId, session }) {
      const [{ total }] = await db.on(session)(exerciseResults.name)
        .join(exercises.name, exercises.column('_id'), exerciseResults.column('exercise_id'))
        .where(exerciseResults.matching({ user_id: userId, is_passed: true }))
        .where(exercises.matching({ type: PATTERN_EXERCISE_TYPES }))
        .countDistinct({ total: exercises.column('_id') });
      return total;
    },

    countCompletedLessons({ userId, session }) {
      return countOf(db.on(session)(lessonProgress.name).where({ user_id: userId, is_completed: true }));
    },

    countExerciseSubmissions({ userId, session }) {
      return countOf(db.on(session)(exerciseResults.name).where({ user_id: userId }));
    },

    countActive() {
      return countOf(definitions().where({ is_active: true }));
    },

    countActiveByCategory() {
      return definitions().where({ is_active: true })
        .select({ _id: 'category' }).count({ count: '*' }).groupBy('category').orderByRaw(BY_CATEGORY, ['category']);
    },

    countCompletedByCategory(userId) {
      const category = achievements.column('category');
      return db.on()(userAchievements.name)
        .join(achievements.name, achievements.column('_id'), userAchievements.column('achievement'))
        .where(userAchievements.matching({ user: userId, is_completed: true }))
        .where(achievements.matching({ is_active: true }))
        .select({ _id: category }).count({ count: '*' }).groupBy(category).orderByRaw(BY_CATEGORY, [category]);
    },

    /** Mỗi huy hiệu có bao nhiêu người đã mở, cho màn quản trị. */
    countCompletedByAchievement() {
      return db.on()(userAchievements.name).where({ is_completed: true })
        .select({ _id: 'achievement_id' }).count({ count: '*' }).groupBy('achievement_id');
    },

    async create(payload) {
      const row = achievements.newRow(payload);
      await definitions().insert(row);
      return findById(row.id);
    },

    /** `null` khi không có huy hiệu này. */
    async updateById(id, updates) {
      await definitions().where({ id }).update(achievements.changes(updates));
      return findById(id);
    },

    /** Xoá định nghĩa; tiến độ của mọi user với nó mất theo khoá ngoại. Trả `false` khi không có. */
    async deleteById(id) {
      return (await definitions().where({ id }).delete()) > 0;
    },
  };
};

export const achievementRepository = createAchievementRepository();

export default achievementRepository;
