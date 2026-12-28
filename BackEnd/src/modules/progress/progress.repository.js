import { database } from '../../shared/db/database.js';
import { exerciseResults, exercises, jlptExams, jlptResults, lessonProgress, lessons, users } from '../../shared/db/tables.js';
import { JLPT_SECTIONS, jlptSectionRepository } from '../jlpt/jlpt-section.repository.js';
import { vietnamDay } from '../streaks/streak-day.sql.js';

/** Mọi truy vấn MySQL của thống kê học tập — chỉ đọc. */
export const createProgressRepository = ({ db = database, sections = jlptSectionRepository } = {}) => {
  const from = (table) => db.on()(table.name);

  const countOf = async (query) => {
    const [{ total }] = await query.count({ total: '*' });
    return total;
  };
  const secondsOf = async (query, column) => {
    const [{ seconds }] = await query.sum({ seconds: column });
    return seconds ?? 0;
  };

  /** `[{ _id: 'YYYY-MM-DD', value }]` theo ngày lịch Việt Nam, cùng cách chia ngày với streak. */
  const byDay = (query, column) => query.select({ _id: vietnamDay(db.on(), column) }).groupBy('_id');

  const completedLessons = () => from(lessonProgress).where({ is_completed: true });

  return {
    /** Tổng số giây làm bài tập của user. */
    sumExerciseSeconds(userId) {
      return secondsOf(from(exerciseResults).where({ user_id: userId }), 'time_spent');
    },

    async findExerciseResultsBetween({ userId, from: start, to }) {
      return from(exerciseResults).select('completed_at', 'time_spent')
        .where({ user_id: userId }).where('completed_at', '>=', start).where('completed_at', '<', to);
    },

    /**
     * Lượt thi JLPT gần nhất kèm đề (cấp, tên, các phần) để quy lại điểm từng phần. Mỗi cặp
     * (người học, đề) chỉ có một dòng được ghi đè khi thi lại, nên "gần nhất" là `updatedAt`.
     */
    async findLatestJlptResult(userId) {
      const row = await from(jlptResults)
        .join(jlptExams.name, jlptExams.column('_id'), jlptResults.column('exam'))
        .select([...jlptResults.columns(), ...jlptExams.refColumns('exam', ['title', 'level'])])
        .where(jlptResults.matching({ user: userId }))
        .orderBy(jlptResults.column('updatedAt'), 'desc')
        .first();
      if (!row) return null;
      const { user_answers: _answers, ...result } = jlptResults.fromRow(row);
      const exam = jlptExams.refFrom(row, 'exam');
      return {
        ...result,
        section_scores: Object.fromEntries(JLPT_SECTIONS.map((section) => [section, result[section]])),
        exam: { ...exam, sections: (await sections.findByExams([exam._id])).get(exam._id) },
      };
    },

    findLessonsStudiedBetween({ userId, from: start, to }) {
      return from(lessonProgress).select('last_studied_at')
        .where({ user_id: userId }).where('last_studied_at', '>=', start).where('last_studied_at', '<', to);
    },

    /** Bài học hoàn thành trong khoảng — cùng nghĩa "bài học xong" với tổng trên dashboard. */
    findLessonsCompletedBetween({ userId, from: start, to }) {
      return completedLessons().select('completed_at')
        .where({ user_id: userId }).where('completed_at', '>=', start).where('completed_at', '<', to);
    },

    /** `[{ _id: level, completed, in_progress }]`, N5 trước. */
    lessonsByLevel(userId) {
      const isCompleted = lessonProgress.column('is_completed');
      return from(lessonProgress)
        .join(lessons.name, lessons.column('_id'), lessonProgress.column('lesson'))
        .where(lessonProgress.matching({ user: userId }))
        .select({ _id: lessons.column('level') })
        .select(db.on().raw('SUM(??) AS completed, SUM(NOT ??) AS in_progress', [isCompleted, isCompleted]))
        .groupBy(lessons.column('level'))
        .orderBy(lessons.column('level'));
    },

    /** `[{ _id: type, count, average_score, passed }]` — đếm theo lượt nộp. */
    exercisesByType(userId) {
      return from(exerciseResults)
        .join(exercises.name, exercises.column('_id'), exerciseResults.column('exercise_id'))
        .where(exerciseResults.matching({ user_id: userId }))
        .select({ _id: exercises.column('type') })
        .count({ count: '*' })
        .avg({ average_score: exerciseResults.column('score') })
        .sum({ passed: exerciseResults.column('is_passed') })
        .groupBy(exercises.column('type'))
        .orderByRaw('CAST(?? AS CHAR)', [exercises.column('type')]);
    },

    countUsers() {
      return countOf(from(users));
    },

    countUsersActiveSince({ since }) {
      return countOf(from(users).where('last_login_at', '>=', since));
    },

    countLessonsCompletedSince({ since }) {
      return countOf(completedLessons().where('completed_at', '>=', since));
    },

    sumExamSecondsSince({ since }) {
      return secondsOf(from(jlptResults).where('taken_at', '>=', since), 'duration');
    },

    dailyRegistrations({ since }) {
      return byDay(from(users).where('created_at', '>=', since), 'created_at').count({ value: '*' });
    },

    /** User có lần đăng nhập **cuối** rơi vào từng ngày — hệ thống không lưu lịch sử đăng nhập. */
    dailyActiveUsers({ since }) {
      return byDay(from(users).where('last_login_at', '>=', since), 'last_login_at').count({ value: '*' });
    },

    dailyLessonsCompleted({ since }) {
      return byDay(completedLessons().where('completed_at', '>=', since), 'completed_at').count({ value: '*' });
    },

    dailyExamMinutes({ since }) {
      return byDay(from(jlptResults).where('taken_at', '>=', since), 'taken_at')
        .select(db.on().raw('SUM(duration) / 60 AS value'));
    },

    /** N1 trước, như thứ tự chữ. */
    levelDistribution() {
      return from(users).select({ _id: 'jlpt_level' }).count({ value: '*' }).groupBy('jlpt_level').orderBy('jlpt_level', 'desc');
    },
  };
};

export const progressRepository = createProgressRepository();

export default progressRepository;
