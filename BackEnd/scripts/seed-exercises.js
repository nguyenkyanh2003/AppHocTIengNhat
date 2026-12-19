
import dotenv from 'dotenv';
import mongoose from 'mongoose';

import Exercise from '../model/Exercise.js';
import Grammar from '../model/Grammar.js';
import Lesson from '../model/Lesson.js';
import { applyPlan, parseFlags, planUpserts, printPlan } from './content-upsert.js';
import { grammarExerciseForLesson, SAMPLE_EXERCISES } from './sample-exercises.js';

dotenv.config({ quiet: true });

const exerciseKey = (exercise) => `${String(exercise.lesson_id)}:${exercise.title}`;

/** Bài tập ngữ pháp dựng từ các mẫu đã gắn với từng bài trong DB, theo thứ tự bài học. */
const grammarRows = async (lessons) => {
  const ids = lessons.flatMap((lesson) => lesson.grammars ?? []);
  const grammars = await Grammar.find({ _id: { $in: ids }, is_active: true }).lean();
  const byId = new Map(grammars.map((grammar) => [String(grammar._id), grammar]));
  return lessons.flatMap((lesson) => {
    const linked = (lesson.grammars ?? []).map((id) => byId.get(String(id))).filter(Boolean);
    const exercise = grammarExerciseForLesson(lesson, linked);
    return exercise ? [{ ...exercise, lesson_id: lesson._id }] : [];
  });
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
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối MongoDB${flags.dryRun ? ' (--dry-run, không ghi)' : ''}`);

  try {
    const titles = [...new Set(SAMPLE_EXERCISES.map((row) => row.lessonTitle))];
    const lessons = await Lesson.find({ title: { $in: titles } }).select('_id title level grammars').sort({ level: -1, order: 1 }).lean();
    const lessonIdOf = new Map(lessons.map((lesson) => [lesson.title, lesson._id]));

    const missing = titles.filter((title) => !lessonIdOf.has(title));
    const rows = [
      ...SAMPLE_EXERCISES.filter((row) => lessonIdOf.has(row.lessonTitle)).map((row) => ({
        ...row.exercise,
        lesson_id: lessonIdOf.get(row.lessonTitle),
      })),
      ...(await grammarRows(lessons)),
    ];

    const existing = await Exercise.find({
      lesson_id: { $in: lessons.map((lesson) => lesson._id) },
      title: { $in: rows.map((row) => row.title) },
    }).lean();
    const { retyped, rest: plan } = splitRetyped(planUpserts({ rows, existing, keyOf: exerciseKey }));
    if (!flags.dryRun) {
      for (const { id, row } of retyped) await Exercise.updateOne({ _id: id }, { $set: { type: row.type } });
      await applyPlan({ model: Exercise, plan, overwrite: flags.overwrite });
    }

    printPlan('Bài tập mẫu', plan, flags);
    console.log(`   đổi loại     ${retyped.length}`);
    if (missing.length > 0) {
      console.log(`\n⚠️  ${missing.length} bài học chưa có trong DB, bỏ qua bài tập của chúng:`);
      for (const title of missing) console.log(`   • ${title}`);
      console.log('   Chạy `node scripts/seed-situational-lessons.js` trước.');
    }
  } finally {
    await mongoose.connection.close();
  }
};

run().catch((error) => {
  console.error('❌ Lỗi:', error.message);
  process.exit(1);
});
