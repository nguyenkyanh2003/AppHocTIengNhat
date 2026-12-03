import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import Vocabulary from '../model/Vocabulary.js';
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
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const vocabularies = await Vocabulary.find().select('word hiragana level examples').lean();
    const updates = planVocabularyExamples({ vocabularies, authored, tatoeba });
    const bySource = (source) => updates.filter((update) => update.source === source).length;
    console.log(`\n📝 ${updates.length} từ sẽ có câu ví dụ: ${bySource('authored')} câu soạn, ${bySource('tatoeba')} câu Tatoeba`);
    for (const update of updates.slice(0, 5)) console.log(`   • ${update.word}: ${update.examples[0].sentence}`);

    if (!apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }
    for (const { id, examples } of updates) {
      await Vocabulary.updateOne({ _id: id, $or: [{ examples: { $exists: false } }, { examples: { $size: 0 } }] }, { $set: { examples } });
    }
    const remaining = await Vocabulary.countDocuments({ $or: [{ examples: { $exists: false } }, { examples: { $size: 0 } }] });
    console.log(`\n🔧 Đã ghi ${updates.length} từ · còn ${remaining} từ chưa có câu ví dụ`);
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
