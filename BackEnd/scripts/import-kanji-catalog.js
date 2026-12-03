import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import { gunzipSync } from 'node:zlib';
import mongoose from 'mongoose';

import Kanji from '../model/Kanji.js';
import Vocabulary from '../model/Vocabulary.js';
import {
  KANJIDIC2_URL,
  KANJI_DATA_URL,
  LEVELS,
  jlptLevelsOf,
  parseKanjidic,
  planCatalog,
  withStoredLevels,
} from './kanji-catalog.js';
import { compactKanjiVg, kanjiVgUrls } from './kanji-strokes.js';

/**
 * Nạp kho Kanji JLPT N5–N1 (khoảng 2.200 chữ) từ dữ liệu mở: âm, nghĩa, số nét,
 * bộ thủ, độ phổ biến, từ ví dụ và nét viết. Nguồn và giấy phép xem
 * `kanji-catalog.js` và `kanji-strokes.js`.
 *
 *   node scripts/import-kanji-catalog.js                    # chỉ đọc: tải và in kế hoạch
 *   node scripts/import-kanji-catalog.js --apply            # ghi
 *   node scripts/import-kanji-catalog.js --levels=N5,N4     # chỉ một số cấp
 *
 * Chữ mới thì thêm; chữ đã có (kể cả chữ quản trị viên tự nhập) chỉ được điền
 * trường còn thiếu, không bao giờ bị ghi đè. Chạy lại an toàn.
 */

const parseFlags = (argv = process.argv.slice(2)) => {
  const flags = { apply: false, levels: LEVELS };
  for (const arg of argv) {
    if (arg === '--apply') flags.apply = true;
    else if (arg.startsWith('--levels=')) flags.levels = arg.slice('--levels='.length).split(',').map((level) => level.trim().toUpperCase());
    else throw new Error(`Cờ không nhận ra: ${arg}`);
  }
  const unknown = flags.levels.filter((level) => !LEVELS.includes(level));
  if (unknown.length > 0) throw new Error(`Cấp không hợp lệ: ${unknown.join(', ')}`);
  return flags;
};

const fetchBuffer = async (url) => {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url}: HTTP ${response.status}`);
  return Buffer.from(await response.arrayBuffer());
};

/** Tải nét KanjiVG cho [characters], 8 chữ một lúc. Chữ lỗi thì bỏ qua và báo. */
const downloadStrokes = async (characters) => {
  const strokes = new Map();
  const failed = [];
  const queue = [...characters];
  const worker = async () => {
    while (queue.length > 0) {
      const character = queue.shift();
      // CDN đôi khi từ chối khi tải dồn dập: mỗi nguồn thử tối đa 2 lần, chờ lâu dần.
      const tries = kanjiVgUrls(character).flatMap((url) => [url, url]);
      for (const [attempt, url] of tries.entries()) {
        try {
          strokes.set(character, compactKanjiVg((await fetchBuffer(url)).toString('utf8')).svg);
          break;
        } catch {
          if (attempt === tries.length - 1) failed.push(character);
          else await new Promise((resolve) => setTimeout(resolve, 400 * (attempt + 1)));
        }
      }
    }
  };
  await Promise.all(Array.from({ length: 8 }, worker));
  return { strokes, failed };
};

const run = async () => {
  const flags = parseFlags();
  console.log('⬇️  Tải KANJIDIC2 và danh sách cấp JLPT…');
  const [kanjidicGz, kanjiData] = await Promise.all([fetchBuffer(KANJIDIC2_URL), fetchBuffer(KANJI_DATA_URL)]);
  const jlptLevels = new Map(
    [...jlptLevelsOf(JSON.parse(kanjiData.toString('utf8')))].filter(([, level]) => flags.levels.includes(level)),
  );
  const vietnamese = JSON.parse(await readFile(new URL('../data/kanji-vi-n5-n4.json', import.meta.url), 'utf8'));

  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const existing = await Kanji.find().select('-__v').lean();
    const levels = withStoredLevels(jlptLevels, existing, flags.levels);
    const entries = parseKanjidic(gunzipSync(kanjidicGz).toString('utf8'), new Set(levels.keys()));
    console.log(`   ${jlptLevels.size} chữ JLPT (${flags.levels.join(', ')}) + ${levels.size - jlptLevels.size} chữ chỉ có trong kho, KANJIDIC2 có ${entries.size} chữ`);
    const vocabularies = await Vocabulary.find().select('word hiragana meaning level').lean();
    const known = new Set(existing.filter((doc) => doc.stroke_order_svg).map((doc) => doc.character));

    console.log(`✍️  Tải nét KanjiVG cho ${[...levels.keys()].filter((c) => !known.has(c)).length} chữ…`);
    const { strokes, failed } = await downloadStrokes([...levels.keys()].filter((c) => !known.has(c)));
    if (failed.length > 0) console.log(`   ✗ không tải được nét: ${failed.join('')}`);

    const { inserts, updates } = planCatalog({ entries, levels, vietnamese, vocabularies, existing, strokes });
    const count = (level) => inserts.filter((doc) => doc.level === level).length;
    console.log(`\n📚 Thêm mới ${inserts.length} chữ: ${LEVELS.map((level) => `${level} ${count(level)}`).join(' · ')}`);
    console.log(`   Điền trường thiếu cho ${updates.length} chữ đã có`);
    console.log(`   Có nghĩa tiếng Việt: ${inserts.filter((doc) => doc.meaning).length}/${inserts.length}`);
    console.log(`   Có từ ví dụ: ${inserts.filter((doc) => doc.examples.length > 0).length}/${inserts.length}`);
    for (const doc of inserts.slice(0, 5)) {
      console.log(`   • ${doc.character} ${doc.hanviet ?? ''} — ${doc.meaning ?? doc.meaning_en} (${doc.stroke_count} nét)`);
    }

    if (!flags.apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }

    // `ordered: true` giữ đúng thứ tự nhập kho, cũng là thứ tự hiện trong app.
    for (let i = 0; i < inserts.length; i += 200) {
      await Kanji.insertMany(inserts.slice(i, i + 200), { ordered: true });
    }
    for (const { id, set } of updates) {
      await Kanji.updateOne({ _id: id }, { $set: set });
    }
    console.log(`\n🔧 Đã thêm ${inserts.length} chữ, cập nhật ${updates.length} chữ · kho có ${await Kanji.countDocuments()} chữ`);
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
