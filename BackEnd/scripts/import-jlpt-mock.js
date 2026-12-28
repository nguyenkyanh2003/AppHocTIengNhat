import { readFile } from 'node:fs/promises';

import { jlptStore, readExams } from './content-store.js';
import { applyPlan, parseFlags, planUpserts, printPlan } from './content-upsert.js';
import { buildMockExam, validateMockExam } from './jlpt-mock.js';
import { runScript } from './run-script.js';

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

  const existing = await readExams(exams.map((exam) => exam.title));
  const plan = planUpserts({ rows: exams, existing, keyOf: (exam) => exam.title });
  if (!flags.dryRun) await applyPlan({ store: jlptStore, plan, overwrite: flags.overwrite });
  printPlan('Đề luyện tập JLPT', plan, flags);
};

await runScript(run);
