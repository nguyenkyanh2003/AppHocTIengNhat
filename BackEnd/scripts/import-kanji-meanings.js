import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import Kanji from '../model/Kanji.js';
import { planKanjiMeanings } from './kanji-meanings.js';

/**
 * Điền nghĩa tiếng Việt (và sửa âm Hán Việt nhập máy) cho Kanji N3–N1
 * (xem `kanji-meanings.js`).
 *
 *   node scripts/import-kanji-meanings.js           # chỉ đọc: in kế hoạch
 *   node scripts/import-kanji-meanings.js --apply   # ghi
 *
 * Chữ đã có nghĩa tiếng Việt không bị đụng tới. Chạy lại an toàn.
 */

const FILES = ['kanji-vi-n3.json', 'kanji-vi-n2.json', 'kanji-vi-n1.json'];

const readVietnamese = async () => {
  const parts = await Promise.all(
    FILES.map(async (file) => JSON.parse(await readFile(new URL(`../data/content/${file}`, import.meta.url), 'utf8'))),
  );
  return Object.assign({}, ...parts);
};

const missingMeaning = { $or: [{ meaning: { $exists: false } }, { meaning: null }, { meaning: '' }] };

const run = async () => {
  const unknown = process.argv.slice(2).filter((flag) => flag !== '--apply');
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = process.argv.includes('--apply');

  const vietnamese = await readVietnamese();
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const kanji = await Kanji.find().select('character hanviet meaning level').lean();
    const updates = planKanjiMeanings({ kanji, vietnamese });
    const before = new Map(kanji.map((item) => [String(item._id), item.hanviet ?? '']));
    const renamed = updates.filter(
      (update) => update.set.hanviet && update.set.hanviet !== before.get(String(update.id)).normalize('NFC'),
    );
    const normalized = updates.filter((update) => update.set.hanviet).length - renamed.length;
    console.log(
      `\n📝 ${updates.length} chữ sẽ có nghĩa tiếng Việt · ${renamed.length} chữ sửa âm Hán Việt · ${normalized} chữ chỉ chuẩn hoá Unicode`,
    );
    for (const update of renamed.slice(0, 12)) {
      console.log(`   • ${update.character}: ${before.get(String(update.id)) || '—'} → ${update.set.hanviet} (${update.set.meaning})`);
    }

    if (!apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }
    for (const { id, set } of updates) {
      await Kanji.updateOne({ _id: id, ...missingMeaning }, { $set: set });
    }
    const remaining = await Kanji.countDocuments(missingMeaning);
    console.log(`\n🔧 Đã ghi ${updates.length} chữ · còn ${remaining} chữ chưa có nghĩa tiếng Việt`);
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
