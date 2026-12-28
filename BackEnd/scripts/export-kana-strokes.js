import { mkdir, writeFile } from 'node:fs/promises';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { KANJIVG_RELEASE, compactKanjiVg, kanjiVgUrls } from './kanji-strokes.js';

/**
 * Xuất nét viết của bảng Kana (hiragana, katakana, kể cả âm đục) từ KanjiVG
 * thành một tệp tài nguyên của app Flutter: `FrontEnd/assets/kana/kana_strokes.json`.
 *
 *   node scripts/export-kana-strokes.js
 *
 * Kana là bảng cố định, không thuộc dữ liệu học viên hay nội dung quản trị
 * sửa được, nên đi cùng app thay vì nằm trong cơ sở dữ liệu như nét Kanji. Mỗi chữ
 * dùng đúng dạng SVG rút gọn của `compactKanjiVg`, để màn luyện viết đọc nét
 * Kana và Kanji bằng cùng một bộ phân tích. KanjiVG theo giấy phép CC BY-SA 3.0.
 */

export const KANA = [
  'あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをん',
  'がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽ',
  'アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヲン',
  'ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポ',
].join('');

const OUTPUT = fileURLToPath(new URL('../../FrontEnd/assets/kana/kana_strokes.json', import.meta.url));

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
  const strokes = {};
  const failures = [];
  for (const character of KANA) {
    try {
      strokes[character] = compactKanjiVg(await download(character)).svg;
    } catch (error) {
      failures.push(`${character}: ${error.message}`);
    }
  }
  if (failures.length > 0) throw new Error(`Không tải được ${failures.length} chữ:\n${failures.join('\n')}`);

  await mkdir(dirname(OUTPUT), { recursive: true });
  const document = { source: `KanjiVG ${KANJIVG_RELEASE} (kanjivg.tagaini.net) · CC BY-SA 3.0`, strokes };
  await writeFile(OUTPUT, `${JSON.stringify(document, null, 1)}\n`);
  console.log(`✅ ${Object.keys(strokes).length} chữ → ${OUTPUT}`);
};

run().catch((error) => {
  console.error(`❌ ${error.message}`);
  process.exitCode = 1;
});
