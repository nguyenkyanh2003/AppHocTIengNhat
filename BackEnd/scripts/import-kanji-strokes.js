import 'dotenv/config';
import mongoose from 'mongoose';

import Kanji from '../model/Kanji.js';
import { KANJIVG_RELEASE, compactKanjiVg, kanjiVgUrls } from './kanji-strokes.js';

/**
 * Nạp thứ tự nét viết từ KanjiVG vào `Kanji.stroke_order_svg` — dữ liệu cho
 * hoạt ảnh thứ tự nét và màn luyện viết trên app.
 *
 *   node scripts/import-kanji-strokes.js            # chỉ đọc: tải và in kế hoạch
 *   node scripts/import-kanji-strokes.js --apply    # ghi những chữ chưa có nét
 *   node scripts/import-kanji-strokes.js --apply --force   # ghi đè cả chữ đã có
 *
 * Tải từ jsDelivr, bản KanjiVG ghim ở `KANJIVG_RELEASE`. Chạy lại an toàn:
 * không `--force` thì chữ đã có nét giữ nguyên. Dữ liệu nạp trước 2026-12-08
 * chưa có `data-parts` (phép cộng hình ở trang chi tiết chữ): chạy lại với
 * `--apply --force` để bổ sung. Dữ liệu KanjiVG theo giấy phép
 * CC BY-SA 3.0 — app ghi nguồn ở màn luyện viết.
 */

const FLAGS = new Set(['--apply', '--force']);

const parseFlags = (argv = process.argv.slice(2)) => {
  const unknown = argv.filter((flag) => !FLAGS.has(flag));
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  return { apply: argv.includes('--apply'), force: argv.includes('--force') };
};

/** jsDelivr trước, GitHub raw dự phòng (xem `kanjiVgUrls`). */
const download = async (character) => {
  let status;
  for (const url of kanjiVgUrls(character)) {
    const response = await fetch(url);
    if (response.ok) return response.text();
    status = response.status;
  }
  throw new Error(`HTTP ${status}`);
};

const run = async () => {
  const flags = parseFlags();
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name} · KanjiVG ${KANJIVG_RELEASE}`);

  try {
    const kanjis = await Kanji.find().select('character stroke_order_svg').sort({ createdAt: 1 }).lean();
    const todo = kanjis.filter((kanji) => flags.force || !kanji.stroke_order_svg);
    console.log(`\n✍️  ${kanjis.length} chữ trong kho, ${todo.length} chữ cần nạp nét`);

    const updates = [];
    const failures = [];
    for (const kanji of todo) {
      try {
        const { svg, strokeCount, radical, parts } = compactKanjiVg(await download(kanji.character));
        updates.push({ id: kanji._id, svg });
        const anatomy = parts.length > 0 ? `, ${parts.join(' + ')}` : '';
        console.log(`   • ${kanji.character}: ${strokeCount} nét${radical ? `, bộ ${radical}` : ''}${anatomy}`);
      } catch (error) {
        failures.push(kanji.character);
        console.log(`   ✗ ${kanji.character}: ${error.message}`);
      }
    }

    if (!flags.apply) {
      console.log(`\n🔍 Chỉ đọc. ${updates.length} chữ sẵn sàng; chạy lại với --apply để ghi.`);
      return failures.length === 0;
    }

    for (const { id, svg } of updates) {
      await Kanji.updateOne({ _id: id }, { $set: { stroke_order_svg: svg } });
    }
    const missing = await Kanji.countDocuments({ $or: [{ stroke_order_svg: null }, { stroke_order_svg: '' }] });
    console.log(`\n🔧 Đã ghi ${updates.length} chữ · còn ${missing} chữ chưa có nét`);
    return failures.length === 0;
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
