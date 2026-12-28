import { database } from '../../shared/db/database.js';
import { exerciseResultAnswers, exerciseResults, exercises } from '../../shared/db/tables.js';
import { exerciseQuestionRepository } from './exercise-question.repository.js';

/**
 * Truy vấn MySQL của việc nộp bài tập.
 *
 * Mọi lệnh nhận `session` để bài nộp và hoạt động học cùng nằm trong một transaction: lưu
 * được kết quả mà không ghi được hoạt động thì người học mất XP, còn ngược lại thì XP
 * không có bài nộp nào đứng sau.
 */
export const createExerciseSubmissionRepository = ({ db = database, questions = exerciseQuestionRepository } = {}) => ({
  async findExercise(id, { session } = {}) {
    const exercise = exercises.fromRow(await db.on(session)(exercises.name).where({ id }).first());
    return exercise && { ...exercise, questions: (await questions.findByExercises([id], { session })).get(id) ?? [] };
  },

  async createResult({ user_answers: answers, ...doc }, { session } = {}) {
    const row = exerciseResults.newRow(doc);
    await db.on(session)(exerciseResults.name).insert(row);
    if (answers.length > 0) {
      await db.on(session)(exerciseResultAnswers.name)
        .insert(answers.map((answer, position) => exerciseResultAnswers.newRow({ ...answer, result: row.id, position })));
    }
    return { ...exerciseResults.fromRow(row), user_answers: answers };
  },

  /**
   * Gọi **ngoài** transaction, sau khi lượt nộp đã commit: dòng bài tập là chỗ mọi người
   * học cùng ghi, xem `exercise-submission.service.js`.
   */
  async incrementAttempts(id) {
    await db.on()(exercises.name).where({ id }).increment('total_attempts', 1);
  },
});

export const exerciseSubmissionRepository = createExerciseSubmissionRepository();

export default exerciseSubmissionRepository;
