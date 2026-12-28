import { database } from '../../shared/db/database.js';
import { exerciseQuestions, exerciseResultAnswers, exerciseResults, exercises, lessons } from '../../shared/db/tables.js';
import { exerciseQuestionRepository } from './exercise-question.repository.js';

const LIST_FIELDS = ['title', 'type', 'level', 'description', 'time_limit', 'total_attempts', 'createdAt'];
const SUMMARY_FIELDS = ['title', 'type', 'level'];
const ID = exercises.column('_id');
const OLDEST_FIRST = [exercises.column('createdAt'), ID];
const NEWEST_RESULT_FIRST = [
  { column: exerciseResults.column('completed_at'), order: 'desc' },
  { column: exerciseResults.column('_id'), order: 'desc' },
];

/** Truy vấn MySQL để xem bài tập và kết quả. Phần nộp bài nằm ở `exercise-submission.repository.js`. */
export const createExerciseRepository = ({ db = database, questions = exerciseQuestionRepository } = {}) => {
  const questionsOf = async (exerciseId) => (await questions.findByExercises([exerciseId])).get(exerciseId) ?? [];

  /** Bài làm của từng kết quả, theo thứ tự câu trong đề: `Map(resultId → câu trả lời)`. */
  const answersOf = async (resultIds) => {
    const rows = await db.on()(exerciseResultAnswers.name).whereIn('result_id', resultIds).orderBy('position');
    return Map.groupBy(rows.map(exerciseResultAnswers.fromRow), (answer) => answer.result);
  };
  const readAnswers = (answers = []) => answers.map(({ _id, result, position, ...answer }) => answer);

  /** `exercise_id` là bài tập ({ _id, ...fields }) thay vì mã, như khi hiện lịch sử. */
  const resultsWithExercise = (fields) => db.on()(exerciseResults.name)
    .join(exercises.name, ID, exerciseResults.column('exercise_id'))
    .select([...exerciseResults.columns(), ...exercises.refColumns('exercise', fields)]);
  const readResult = (row) => ({ ...exerciseResults.fromRow(row), exercise_id: exercises.refFrom(row, 'exercise') });

  const findOwnResult = async ({ id, userId }, fields) => {
    const row = await resultsWithExercise(fields).where(exerciseResults.matching({ _id: id, user_id: userId })).first();
    if (!row) return null;
    const result = readResult(row);
    const [answers, items] = await Promise.all([answersOf([id]), questionsOf(result.exercise_id._id)]);
    return { ...result, user_answers: readAnswers(answers.get(id)), exercise_id: { ...result.exercise_id, questions: items } };
  };

  return {
    /** Bài đang mở, kèm `question_count`, không kèm câu hỏi: trong đó có đáp án của bài. */
    async findActive(filter) {
      const rows = await db.on()(exercises.name)
        .select(exercises.columns(LIST_FIELDS))
        .select({ question_count: db.on()(exerciseQuestions.name).count('*').where(exerciseQuestions.column('exercise'), db.on().ref(ID)) })
        .where(exercises.matching({ ...filter, is_active: true }))
        .orderBy(OLDEST_FIRST);
      return rows.map((row) => ({ ...exercises.fromRow(row), question_count: row.question_count }));
    },

    async findActiveById(id) {
      const row = await db.on()(exercises.name)
        .join(lessons.name, lessons.column('_id'), exercises.column('lesson_id'))
        .select([...exercises.columns(), ...lessons.refColumns('lesson', ['title', 'level'])])
        .where(exercises.matching({ _id: id, is_active: true }))
        .first();
      if (!row) return null;
      return { ...exercises.fromRow(row), lesson_id: lessons.refFrom(row, 'lesson'), questions: await questionsOf(id) };
    },

    async findHistoryPage({ userId, skip, limit }) {
      const rows = await resultsWithExercise(SUMMARY_FIELDS)
        .where(exerciseResults.matching({ user_id: userId }))
        .orderBy(NEWEST_RESULT_FIRST)
        .offset(skip)
        .limit(limit);
      const answers = await answersOf(rows.map((row) => row.id));
      return rows.map((row) => ({ ...readResult(row), user_answers: readAnswers(answers.get(row.id)) }));
    },

    async countHistory(userId) {
      const [{ total }] = await db.on()(exerciseResults.name).where({ user_id: userId }).count({ total: '*' });
      return total;
    },

    /** Đủ để biết câu nào của một kết quả chưa đúng: các câu trong đề và bài làm. */
    findReviewSource(key) {
      return findOwnResult(key, ['is_active']);
    },

    /** Kết quả của chính người dùng, kèm đề đầy đủ (đáp án, lời giải) để xem lại. */
    findResult(key) {
      return findOwnResult(key, SUMMARY_FIELDS);
    },
  };
};

export const exerciseRepository = createExerciseRepository();
