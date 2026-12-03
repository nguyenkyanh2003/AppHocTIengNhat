import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import { planKanjiMeanings } from '../scripts/kanji-meanings.js';

test('chữ nhập máy chưa có nghĩa: điền nghĩa và sửa âm Hán Việt lấy nhầm', () => {
  const updates = planKanjiMeanings({
    kanji: [
      { _id: 'k1', character: '戦', hanviet: 'Khuyết' },
      { _id: 'k2', character: '党', hanviet: 'Đảng', meaning: '' },
    ],
    vietnamese: { 戦: ['Chiến', 'chiến tranh'], 党: ['Đảng', 'đảng phái'] },
  });
  assert.deepEqual(updates, [
    { id: 'k1', character: '戦', set: { meaning: 'chiến tranh', hanviet: 'Chiến' } },
    { id: 'k2', character: '党', set: { meaning: 'đảng phái' } },
  ]);
});

test('chữ đã có nghĩa giữ nguyên; chữ không có trong tệp hoặc mục thiếu nghĩa bị bỏ', () => {
  const updates = planKanjiMeanings({
    kanji: [
      { _id: 'k1', character: '学', hanviet: 'Học', meaning: 'học' },
      { _id: 'k2', character: '鬱', hanviet: 'Uất' },
      { _id: 'k3', character: '凪', hanviet: 'Dĩ' },
    ],
    vietnamese: { 学: ['Học', 'khác'], 凪: ['Chỉ', '  '] },
  });
  assert.deepEqual(updates, []);
});

test('tệp soạn tay N3–N1 đúng dạng: mỗi chữ có âm Hán Việt và nghĩa, không trùng giữa các cấp', () => {
  const seen = new Map();
  for (const level of ['n3', 'n2', 'n1']) {
    const data = JSON.parse(readFileSync(new URL(`../data/content/kanji-vi-${level}.json`, import.meta.url), 'utf8'));
    for (const [character, entry] of Object.entries(data)) {
      assert.equal([...character].length, 1, `${level}: "${character}" không phải một chữ`);
      assert.ok(Array.isArray(entry) && entry.length === 2, `${level}: ${character} sai dạng`);
      const [hanviet, meaning] = entry;
      assert.match(hanviet, /^\p{Lu}\p{Ll}*$/u, `${level}: âm Hán Việt của ${character} là "${hanviet}"`);
      assert.ok(meaning.trim().length > 0, `${level}: ${character} thiếu nghĩa`);
      assert.ok(!seen.has(character), `${character} có ở cả ${seen.get(character)} và ${level}`);
      seen.set(character, level);
    }
  }
  assert.equal(seen.size, 363 + 366 + 1231);
});

test('âm Hán Việt dạng tổ hợp (NFD) được viết lại ở dạng dựng sẵn (NFC)', () => {
  const [update] = planKanjiMeanings({
    kanji: [{ _id: 'k1', character: '続', hanviet: 'Tục'.normalize('NFD') }],
    vietnamese: { 続: ['Tục'.normalize('NFD'), 'tiếp tục'] },
  });
  assert.equal(update.set.hanviet, 'Tục'.normalize('NFC'));
});
