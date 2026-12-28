import { achievements } from '../src/shared/db/tables.js';
import { ACHIEVEMENTS } from './achievement-catalog.js';
import { readAll, tableStore } from './content-store.js';
import { applyPlan, planUpserts, printPlan } from './content-upsert.js';
import { runScript } from './run-script.js';

/**
 * Nạp danh mục huy hiệu. Danh mục trong mã nguồn luôn thắng: huy hiệu đã có được cập nhật
 * theo tên và giữ nguyên mã, nên tiến độ người học vẫn trỏ đúng.
 *
 *   node scripts/seedAchievements.js [--dry-run]
 */
const run = async () => {
  const dryRun = process.argv.includes('--dry-run');
  const existing = await readAll(achievements, { where: { name: ACHIEVEMENTS.map((badge) => badge.name) } });
  const plan = planUpserts({ rows: ACHIEVEMENTS, existing, keyOf: (badge) => badge.name });
  if (!dryRun) await applyPlan({ store: tableStore(achievements), plan, overwrite: true });
  printPlan('Huy hiệu', plan, { dryRun, overwrite: true });
};

await runScript(run);
