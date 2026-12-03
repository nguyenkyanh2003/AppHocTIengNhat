import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import JLPT from '../model/JLPT.js';
import { applyPlan, parseFlags, planUpserts, printPlan } from './content-upsert.js';
import { buildMockExam, validateMockExam } from './jlpt-mock.js';

/**
 * Nạp đề luyện tập JLPT N5–N1 soạn riêng (xem `jlpt-mock.js`).
 *
 *   node scripts/import-jlpt-mock.js              # tạo đề chưa có
 *   node scripts/import-jlpt-mock.js --dry-run    # chỉ in kế hoạch
 *   node scripts/import-jlpt-mock.js --overwrite  # ghi đè đề đã có cùng tiêu đề
 */

const LEVELS = ['n5', 'n4', 'n3', 'n2', 'n1'];

const run = async () => {
  const flags = parseFlags();
  const raws = await Promise.all(
    LEVELS.map(async (level) =>
      JSON.parse(await readFile(new URL(`../data/content/jlpt-mock-${level}.json`, import.meta.url), 'utf8')),
    ),
  );
  const problems = raws.flatMap((raw) => validateMockExam(raw).map((problem) => `${raw.title}: ${problem}`));
  if (problems.length > 0) throw new Error(`Đề không hợp lệ:\n${problems.join('\n')}`);
  const exams = raws.map(buildMockExam);
  for (const exam of exams) console.log(`   • ${exam.title}: ${exam.total_score} điểm, đỗ từ ${exam.pass_score}`);

  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  try {
    const existing = await JLPT.find({ title: { $in: exams.map((exam) => exam.title) } }).lean();
    const plan = planUpserts({ rows: exams, existing, keyOf: (exam) => exam.title });
    if (!flags.dryRun) await applyPlan({ model: JLPT, plan, overwrite: flags.overwrite });
    printPlan('Đề luyện tập JLPT', plan, flags);
    return true;
  } finally {
    await mongoose.disconnect();
  }
};

run()
  .then((ok) => process.exit(ok ? 0 : 1))
  .catch((error) => {
    console.error('❌', error.message);
    process.exit(1);
  });
