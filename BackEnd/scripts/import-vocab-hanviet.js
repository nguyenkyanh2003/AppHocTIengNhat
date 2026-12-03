import 'dotenv/config';
import mongoose from 'mongoose';

import Kanji from '../model/Kanji.js';
import Vocabulary from '../model/Vocabulary.js';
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

const blankHanviet = { $or: [{ hanviet: { $exists: false } }, { hanviet: null }, { hanviet: '' }] };

const run = async () => {
  const unknown = process.argv.slice(2).filter((flag) => flag !== '--apply');
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = process.argv.includes('--apply');

  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const [vocabularies, kanji] = await Promise.all([
      Vocabulary.find({ $or: [blankHanviet, { word: { $in: Object.keys(HANVIET_OVERRIDES) } }] })
        .select('word hanviet level')
        .lean(),
      Kanji.find().select('character hanviet').lean(),
    ]);
    const updates = planVocabularyHanviet({ vocabularies, kanji });
    console.log(`\n📝 ${updates.length}/${vocabularies.length} từ trống âm Hán Việt sẽ được điền`);
    for (const update of updates.slice(0, 10)) console.log(`   • ${update.word} → ${update.hanviet}`);

    if (!apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }
    const current = new Map(vocabularies.map((item) => [String(item._id), item.hanviet]));
    for (const { id, hanviet } of updates) {
      // Chỉ ghi khi âm vẫn như lúc đọc: trống, hoặc đúng âm ghép máy sắp được sửa.
      const before = current.get(String(id));
      const guard = before ? { hanviet: before } : blankHanviet;
      await Vocabulary.updateOne({ _id: id, ...guard }, { $set: { hanviet } });
    }
    console.log(`\n🔧 Đã ghi ${updates.length} từ`);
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
