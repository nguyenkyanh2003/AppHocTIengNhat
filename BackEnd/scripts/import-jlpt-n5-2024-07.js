import 'dotenv/config';
import { access, copyFile, mkdir, readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import JLPT from '../model/JLPT.js';
import { applyPlan, parseFlags, planUpserts, printPlan } from './content-upsert.js';
import { audioFilesOf, linkExamAudio } from './jlpt-audio.js';
import { buildMockExam, validateMockExam } from './jlpt-mock.js';

/**
 * Nạp đề N5 tháng 7/2024 kèm phần Nghe tháng 7/2017.
 *
 *   node scripts/import-jlpt-n5-2024-07.js              # tạo đề, chép file nghe
 *   node scripts/import-jlpt-n5-2024-07.js --dry-run    # chỉ in kế hoạch
 *   node scripts/import-jlpt-n5-2024-07.js --overwrite  # ghi đè đề đã có
 *
 * File nghe có bản quyền nên không nằm trong git: phải có sẵn ở
 * `data/jlpt/n5-2024-07/`. Script chép chúng vào `uploads/` là nơi server phát.
 */

const EXAM = 'n5-2024-07';
const AUDIO_SOURCE = new URL(`../data/jlpt/${EXAM}/`, import.meta.url);
const AUDIO_TARGET = new URL(`../uploads/DeThi/${EXAM}/`, import.meta.url);

const missingFiles = async (files) => {
  const checks = await Promise.all(
    files.map((file) =>
      access(new URL(file, AUDIO_SOURCE)).then(
        () => null,
        () => file,
      ),
    ),
  );
  return checks.filter(Boolean);
};

const run = async () => {
  const flags = parseFlags();
  const raw = JSON.parse(await readFile(new URL(`../data/content/jlpt-${EXAM}.json`, import.meta.url), 'utf8'));

  const problems = validateMockExam(raw);
  if (problems.length > 0) throw new Error(`Đề không hợp lệ:\n${problems.join('\n')}`);

  const files = audioFilesOf(raw);
  const missing = await missingFiles(files);
  if (missing.length > 0) throw new Error(`Thiếu file nghe trong data/jlpt/${EXAM}/: ${missing.join(', ')}`);

  const exam = buildMockExam(linkExamAudio(raw, `/uploads/DeThi/${EXAM}`));

  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  try {
    const existing = await JLPT.find({ title: exam.title }).lean();
    const plan = planUpserts({ rows: [exam], existing, keyOf: (doc) => doc.title });
    if (!flags.dryRun) {
      // Chép file trước khi ghi đề: đề hiện ra là nghe được ngay.
      await mkdir(AUDIO_TARGET, { recursive: true });
      await Promise.all(files.map((file) => copyFile(new URL(file, AUDIO_SOURCE), new URL(file, AUDIO_TARGET))));
      await applyPlan({ model: JLPT, plan, overwrite: flags.overwrite });
    }
    printPlan(exam.title, plan, flags);
    console.log(`   file nghe    ${files.length}`);
  } finally {
    await mongoose.disconnect();
  }
};

run()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌', error.message);
    process.exit(1);
  });
