import { test } from 'node:test';
import assert from 'node:assert/strict';

import { planVocabularyExamples, vocabularyKey } from '../scripts/vocab-examples.js';

const sentence = (text) => ({ sentence: text, meaning: `nghĩa của ${text}` });

test('từ chưa có ví dụ: câu soạn tay trước, không có thì câu Tatoeba', () => {
  const vocabularies = [
    { _id: 'v1', word: '食堂', hiragana: 'しょくどう', examples: [] },
    { _id: 'v2', word: '犬', hiragana: 'いぬ' },
    { _id: 'v3', word: '猫', hiragana: 'ねこ', examples: [] },
  ];
  const updates = planVocabularyExamples({
    vocabularies,
    authored: { '食堂|しょくどう': [sentence('食堂で食べます。')] },
    tatoeba: { '食堂|しょくどう': [sentence('Tatoeba')], '犬|いぬ': [sentence('あれは犬かな？')] },
  });

  assert.deepEqual(updates.map((u) => [u.id, u.source, u.examples[0].sentence]), [
    ['v1', 'authored', '食堂で食べます。'],
    ['v2', 'tatoeba', 'あれは犬かな？'],
  ]);
});

test('từ đã có ví dụ giữ nguyên; câu thiếu nghĩa bị bỏ', () => {
  const updates = planVocabularyExamples({
    vocabularies: [
      { _id: 'v1', word: '明日', hiragana: 'あした', examples: [sentence('明日、学校に行きます。')] },
      { _id: 'v2', word: '水', hiragana: 'みず', examples: [] },
    ],
    tatoeba: { '明日|あした': [sentence('khác')], '水|みず': [{ sentence: '水です。', meaning: ' ' }] },
  });
  assert.deepEqual(updates, []);
});

test('khoá ghép từ và cách đọc, để hai từ cùng mặt chữ khác cách đọc không lẫn nhau', () => {
  assert.equal(vocabularyKey({ word: '止めます', hiragana: 'やめます' }), '止めます|やめます');
});
