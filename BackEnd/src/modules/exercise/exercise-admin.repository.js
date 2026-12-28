import { database } from '../../shared/db/database.js';
import { exerciseQuestions, exerciseResults, exercises, lessons } from '../../shared/db/tables.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { exerciseQuestionRepository } from './exercise-question.repository.js';

const SEARCHED_FIELDS = ['title'];
const ID = exercises.column('_id');
const NEWEST_FIRST = [{ column: exercises.column('createdAt'), order: 'desc' }, { column: ID, order: 'desc' }];

/** `lesson_id` là `{ _id, title, level }` của bài học. */
const read = (row) => ({ ...exercises.fromRow(row), lesson_id: lessons.refFrom(row, 'lesson') });

/** Truy vấn MySQL của phần quản trị bài tập: thấy cả bài đang ẩn và đáp án đúng. */
export const createExerciseAdminRepository = ({
  db = database,
  questions = exerciseQuestionRepository,
  unitOfWork = defaultUnitOfWork,
} = {}) => {
  const withLesson = () => db.on()(exercises.name)
    .join(lessons.name, lessons.column('_id'), exercises.column('lesson_id'))
    .select([...exercises.columns(), ...lessons.refColumns('lesson', ['title', 'level'])]);

  const findById = async (id) => {
    const row = await withLesson().where(ID, id).first();
    if (!row) return null;
    return { ...read(row), questions: (await questions.findByExercises([id])).get(id) ?? [] };
  };

  return {
    findById,

    /** Kèm `question_count`, không kèm câu hỏi. */
    async findPage({ filter, skip, limit }) {
      const rows = await withLesson()
        .select({ question_count: db.on()(exerciseQuestions.name).count('*').where(exerciseQuestions.column('exercise'), db.on().ref(ID)) })
        .where(exercises.matching(filter, SEARCHED_FIELDS))
        .orderBy(NEWEST_FIRST)
        .offset(skip)
        .limit(limit);
      return rows.map((row) => ({ ...read(row), question_count: row.question_count }));
    },

    async count(filter) {
      const [{ total }] = await db.on()(exercises.name).where(exercises.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
      return total;
    },

    async lessonExists(id) {
      return Boolean(await db.on()(lessons.name).where({ id }).first('id'));
    },

    async hasResults(id) {
      return Boolean(await db.on()(exerciseResults.name).where({ exercise_id: id }).first('id'));
    },

    async create({ questions: items, ...doc }) {
      const row = exercises.newRow(doc);
      await unitOfWork.run(async ({ session }) => {
        await db.on(session)(exercises.name).insert(row);
        await questions.replaceAll(row.id, items, { session });
      });
      return findById(row.id);
    },

    /** `null` khi không có bài này. */
    async updateById({ id, set: { questions: items, ...set } }) {
      const found = await unitOfWork.run(async ({ session }) => {
        const matched = await db.on(session)(exercises.name).where({ id }).update(exercises.changes(set));
        if (matched > 0 && items) await questions.replaceAll(id, items, { session });
        return matched > 0;
      });
      return found ? findById(id) : null;
    },

    async deleteById(id) {
      return (await db.on()(exercises.name).where({ id }).delete()) > 0;
    },
  };
};

export const exerciseAdminRepository = createExerciseAdminRepository();
