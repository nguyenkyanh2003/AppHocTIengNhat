import { exerciseAdminRepository } from '../src/modules/exercise/exercise-admin.repository.js';
import { exerciseQuestionRepository } from '../src/modules/exercise/exercise-question.repository.js';
import { exercises, grammars as grammarTable } from '../src/shared/db/tables.js';
import { readAll, readLessons } from './content-store.js';
import { applyPlan, parseFlags, planUpserts, printPlan } from './content-upsert.js';
import { runScript } from './run-script.js';
import { grammarExerciseForLesson, SAMPLE_EXERCISES } from './sample-exercises.js';

const exerciseKey = (exercise) => `${exercise.lesson_id}:${exercise.title}`;

/** Bài tập ngữ pháp dựng từ các mẫu đã gắn với từng bài trong DB, theo thứ tự bài học. */
const grammarRows = async (lessons) => {
  const grammars = await readAll(grammarTable, { where: { is_active: true } });
  const byId = new Map(grammars.map((grammar) => [grammar._id, grammar]));
  return lessons.flatMap((lesson) => {
    const linked = lesson.grammars.map((id) => byId.get(id)).filter(Boolean);
    const exercise = grammarExerciseForLesson(lesson, linked);
    return exercise ? [{ ...exercise, lesson_id: lesson._id }] : [];
  });
};

/** Bài tập đã có của các bài học này, kèm câu hỏi và đáp án. */
const readExercises = async (lessons) => {
  const stored = await readAll(exercises, { where: { lesson_id: lessons.map((lesson) => lesson._id) } });
  const questions = await exerciseQuestionRepository.findByExercises(stored.map((exercise) => exercise._id));
  return stored.map((exercise) => ({ ...exercise, questions: questions.get(exercise._id) ?? [] }));
};

/**
 * Bài tập chỉ khác ở loại thì sửa luôn, không cần `--overwrite`: loại chỉ để
 * lọc danh sách, còn câu hỏi và `_id` đáp án mà kết quả cũ trỏ tới giữ nguyên.
 */
const splitRetyped = (plan) => {
  const isRetyped = ({ fields }) => fields.length === 1 && fields[0] === 'type';
  return {
    retyped: plan.update.filter(isRetyped),
    rest: { ...plan, update: plan.update.filter((item) => !isRetyped(item)) },
  };
};

const run = async () => {
  const flags = parseFlags();

  const titles = [...new Set(SAMPLE_EXERCISES.map((row) => row.lessonTitle))];
  const lessons = (await readLessons()).filter((lesson) => titles.includes(lesson.title));
  const lessonIdOf = new Map(lessons.map((lesson) => [lesson.title, lesson._id]));

  const missing = titles.filter((title) => !lessonIdOf.has(title));
  const rows = [
    ...SAMPLE_EXERCISES.filter((row) => lessonIdOf.has(row.lessonTitle)).map((row) => ({
      ...row.exercise,
      lesson_id: lessonIdOf.get(row.lessonTitle),
    })),
    ...(await grammarRows(lessons)),
  ];

  const existing = await readExercises(lessons);
  const { retyped, rest: plan } = splitRetyped(planUpserts({ rows, existing, keyOf: exerciseKey }));
  if (!flags.dryRun) {
    for (const { id, row } of retyped) await exerciseAdminRepository.updateById({ id, set: { type: row.type } });
    await applyPlan({ store: exerciseAdminRepository, plan, overwrite: flags.overwrite });
  }

  printPlan('Bài tập mẫu', plan, flags);
  console.log(`   đổi loại     ${retyped.length}`);
  if (missing.length > 0) {
    console.log(`\n⚠️  ${missing.length} bài học chưa có trong DB, bỏ qua bài tập của chúng:`);
    for (const title of missing) console.log(`   • ${title}`);
    console.log('   Chạy `node scripts/seed-situational-lessons.js` trước.');
  }
};

await runScript(run);
