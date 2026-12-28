import { database } from '../../shared/db/database.js';
import { newId } from '../../shared/db/new-id.js';
import { exerciseAnswers, exerciseQuestions, exercises } from '../../shared/db/tables.js';

const groupBy = (docs, field) => Map.groupBy(docs, (doc) => doc[field]);

/**
 * Câu hỏi và đáp án của bài tập: hai bảng riêng, nhưng bài tập luôn được đọc và ghi cả
 * bộ, nên các repository của module dùng chung chỗ này.
 */
export const createExerciseQuestionRepository = ({ db = database } = {}) => {
  const read = async (table, field, ids, session) =>
    (await db.on(session)(table.name).where(table.matching({ [field]: ids })).orderBy('position')).map(table.fromRow);

  /** Ghi đè theo `id`: dòng đã có thì sửa, dòng mới thì thêm. Chỉ gọi với id đã biết là của bài này. */
  const upsert = async (table, docs, session) => {
    const rows = docs.map((doc) => table.toRow(doc));
    const { id: _id, ...rest } = rows[0];
    await db.on(session)(table.name).insert(rows).onConflict('id').merge(Object.keys(rest));
  };

  /**
   * Giữ `_id` client gửi lại khi nó đúng là của bài này, còn lại sinh mã mới. Tin mã client
   * gửi thì một yêu cầu sửa bài A ghi đè được câu hỏi của bài B.
   */
  const keepOwnIds = (items, ownIds) => {
    const available = new Set(ownIds);
    return items.map((item) => ({ ...item, _id: available.delete(item._id) ? item._id : newId() }));
  };

  /** Gắn đáp án vào từng câu, đúng thứ tự trong đề. */
  const withAnswers = async (questions, session) => {
    const answers = groupBy(await read(exerciseAnswers, 'question', questions.map((question) => question._id), session), 'question');
    return questions.map(({ position, ...question }) => ({
      ...question,
      answers: (answers.get(question._id) ?? []).map(({ question: _question, position: _position, ...answer }) => answer),
    }));
  };

  return {
    /** Câu hỏi kèm đáp án, đúng thứ tự trong đề, gom theo bài: `Map(exerciseId → câu hỏi)`. */
    async findByExercises(exerciseIds, { session } = {}) {
      const questions = await withAnswers(await read(exerciseQuestions, 'exercise', exerciseIds, session), session);
      return new Map([...groupBy(questions, 'exercise')].map(([id, own]) => [id, own.map(({ exercise, ...question }) => question)]));
    },

    /** Các câu nêu tên thuộc bài **đang mở**, kèm cấp độ và tên bài: đủ để dựng thẻ ôn câu làm sai. */
    async findActiveByIds(ids) {
      const rows = await db.on()(exerciseQuestions.name)
        .join(exercises.name, exercises.column('_id'), exerciseQuestions.column('exercise'))
        .where(exerciseQuestions.matching({ _id: ids }))
        .where(exercises.matching({ is_active: true }))
        .select([...exerciseQuestions.columns(), ...exercises.refColumns('exercise', ['title', 'level'])]);
      const exerciseOf = new Map(rows.map((row) => [row.id, exercises.refFrom(row, 'exercise')]));
      return (await withAnswers(rows.map(exerciseQuestions.fromRow))).map(({ exercise, ...question }) => {
        const { level, title } = exerciseOf.get(question._id);
        return { ...question, level, exercise_title: title };
      });
    },

    /**
     * Ghi cả bộ câu hỏi của một bài. Câu và đáp án gửi lại kèm `_id` thì giữ mã, vì kết quả
     * đã nộp và thẻ ôn đang trỏ tới; câu không còn trong danh sách thì xoá.
     */
    async replaceAll(exerciseId, questions, { session }) {
      const query = db.on(session);
      const ownQuestions = await query(exerciseQuestions.name).where({ exercise_id: exerciseId }).pluck('id');
      const ownAnswers = await query(exerciseAnswers.name).whereIn('question_id', ownQuestions).select('id', 'question_id');
      const answersOf = Map.groupBy(ownAnswers, (row) => row.question_id);

      const kept = keepOwnIds(questions, ownQuestions).map(({ answers, ...question }, position) => {
        const own = (answersOf.get(question._id) ?? []).map((row) => row.id);
        return {
          question: { _id: question._id, exercise: exerciseId, position, content: question.content, explanation: question.explanation ?? null },
          answers: keepOwnIds(answers, own).map(({ _id, content, is_correct }, order) => ({
            _id, question: question._id, position: order, content, is_correct,
          })),
        };
      });
      const keptQuestions = kept.map((entry) => entry.question);
      const keptAnswers = kept.flatMap((entry) => entry.answers);

      await query(exerciseQuestions.name).where({ exercise_id: exerciseId }).whereNotIn('id', keptQuestions.map((doc) => doc._id)).delete();
      await query(exerciseAnswers.name).whereIn('question_id', ownQuestions).whereNotIn('id', keptAnswers.map((doc) => doc._id)).delete();
      await upsert(exerciseQuestions, keptQuestions, session);
      await upsert(exerciseAnswers, keptAnswers, session);
    },
  };
};

export const exerciseQuestionRepository = createExerciseQuestionRepository();
