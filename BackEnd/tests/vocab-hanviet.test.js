import { test } from 'node:test';
import assert from 'node:assert/strict';

import { composeHanviet, planVocabularyHanviet } from '../scripts/vocab-hanviet.js';

const hanvietOf = new Map([
  ['自', 'Tự'],
  ['転', 'Chuyển'],
  ['車', 'Xa'],
  ['起', 'Khởi'],
  ['人', 'Nhân'],
  ['続', 'Tục'.normalize('NFD')],
]);

test('ghép âm từng chữ theo cách kho đang ghi: in hoa, cách nhau, bỏ kana', () => {
  assert.equal(composeHanviet('自転車', hanvietOf), 'TỰ CHUYỂN XA');
  assert.equal(composeHanviet('起きる', hanvietOf), 'KHỞI');
  assert.equal(composeHanviet('人々', hanvietOf), 'NHÂN NHÂN');
  assert.equal(composeHanviet('続く', hanvietOf), 'TỤC'.normalize('NFC'));
});

test('thiếu âm của một chữ hoặc từ không có Kanji thì không ghép', () => {
  assert.equal(composeHanviet('自分', hanvietOf), null);
  assert.equal(composeHanviet('コピー', hanvietOf), null);
});

test('chỉ điền từ đang trống, giữ nguyên âm đã có', () => {
  const updates = planVocabularyHanviet({
    vocabularies: [
      { _id: 'v1', word: '自転車', hanviet: '' },
      { _id: 'v2', word: '人', hanviet: 'NHƠN' },
      { _id: 'v3', word: '箸' },
    ],
    kanji: [...hanvietOf].map(([character, hanviet]) => ({ character, hanviet })),
    overrides: {},
  });
  assert.deepEqual(updates, [{ id: 'v1', word: '自転車', hanviet: 'TỰ CHUYỂN XA' }]);
});

test('âm soạn tay: điền từ có chữ ngoài kho và sửa âm ghép máy, không đụng âm người khác đã sửa', () => {
  const kanji = [
    { character: '二', hanviet: 'Nhị' },
    { character: '行', hanviet: 'Hành' },
  ];
  const overrides = { 二行: 'NHỊ HÀNG', 箸: 'TRỢ', 咳: 'KHÁI' };
  const updates = planVocabularyHanviet({
    vocabularies: [
      { _id: 'v1', word: '二行', hanviet: 'NHỊ HÀNH' },
      { _id: 'v2', word: '箸' },
      { _id: 'v3', word: '咳', hanviet: 'KHÁI THẤU' },
      { _id: 'v4', word: '二行', hanviet: 'NHỊ HÀNG' },
    ],
    kanji,
    overrides,
  });
  assert.deepEqual(updates, [
    { id: 'v1', word: '二行', hanviet: 'NHỊ HÀNG' },
    { id: 'v2', word: '箸', hanviet: 'TRỢ' },
  ]);
});
