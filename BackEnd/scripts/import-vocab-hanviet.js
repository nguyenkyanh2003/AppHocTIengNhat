import { kanjis, vocabularies as vocabularyTable } from '../src/shared/db/tables.js';
import { readAll, tableStore } from './content-store.js';
import { runScript } from './run-script.js';
import { HANVIET_OVERRIDES, planVocabularyHanviet } from './vocab-hanviet.js';

/**
 * Điền âm Hán Việt cho từ vựng còn trống, ghép từ kho Kanji
 * (xem `vocab-hanviet.js`).
 *
 *   node scripts/import-vocab-hanviet.js           # chỉ đọc: in kế hoạch
 *   node scripts/import-vocab-hanviet.js --apply   # ghi
 *
 * Từ đã có âm Hán Việt không bị đụng tới, trừ âm ghép máy của từ có âm soạn
 * tay trong `HANVIET_OVERRIDES`. Chạy lại an toàn.
 */

const run = async () => {
  const unknown = process.argv.slice(2).filter((flag) => flag !== '--apply');
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = process.argv.includes('--apply');


  const [words, kanji] = await Promise.all([
    readAll(vocabularyTable, { fields: ['word', 'hanviet', 'level'] }),
    readAll(kanjis, { fields: ['character', 'hanviet'] }),
  ]);
  const vocabularies = words.filter(({ word, hanviet }) => !hanviet || Object.hasOwn(HANVIET_OVERRIDES, word));
  const updates = planVocabularyHanviet({ vocabularies, kanji });
  console.log(`\n📝 ${updates.length}/${vocabularies.length} từ trống âm Hán Việt sẽ được điền`);
  for (const update of updates.slice(0, 10)) console.log(`   • ${update.word} → ${update.hanviet}`);

  if (!apply) {
    console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
    return;
  }
  const store = tableStore(vocabularyTable);
  for (const { id, hanviet } of updates) await store.updateById({ id, set: { hanviet } });
  console.log(`\n🔧 Đã ghi ${updates.length} từ`);
};

await runScript(run);
