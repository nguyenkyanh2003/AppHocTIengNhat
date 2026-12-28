import { readFile } from 'node:fs/promises';

import { vocabularies as vocabularyTable } from '../src/shared/db/tables.js';
import { readAll, tableStore } from './content-store.js';
import { runScript } from './run-script.js';
import { planVocabularyExamples } from './vocab-examples.js';

/**
 * Điền câu ví dụ cho từ vựng chưa có ví dụ (xem `vocab-examples.js`).
 *
 *   node scripts/import-vocab-examples.js           # chỉ đọc: in kế hoạch
 *   node scripts/import-vocab-examples.js --apply   # ghi
 *
 * Từ đã có ví dụ không bị đụng tới. Chạy lại an toàn.
 */

const readExamples = async (file) =>
  JSON.parse(await readFile(new URL(`../data/content/${file}`, import.meta.url), 'utf8')).examples;

const run = async () => {
  const unknown = process.argv.slice(2).filter((flag) => flag !== '--apply');
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = process.argv.includes('--apply');

  const [authored, tatoeba] = await Promise.all([
    readExamples('vocab-examples-authored.json'),
    readExamples('vocab-examples-tatoeba.json'),
  ]);

  const vocabularies = await readAll(vocabularyTable, { fields: ['word', 'hiragana', 'level', 'examples'] });
  const updates = planVocabularyExamples({ vocabularies, authored, tatoeba });
  const bySource = (source) => updates.filter((update) => update.source === source).length;
  console.log(`\n📝 ${updates.length} từ sẽ có câu ví dụ: ${bySource('authored')} câu soạn, ${bySource('tatoeba')} câu Tatoeba`);
  for (const update of updates.slice(0, 5)) console.log(`   • ${update.word}: ${update.examples[0].sentence}`);

  if (!apply) {
    console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
    return;
  }
  const store = tableStore(vocabularyTable);
  for (const { id, examples } of updates) await store.updateById({ id, set: { examples } });
  const remaining = vocabularies.filter((word) => word.examples.length === 0).length - updates.length;
  console.log(`\n🔧 Đã ghi ${updates.length} từ · còn ${remaining} từ chưa có câu ví dụ`);
};

await runScript(run);
