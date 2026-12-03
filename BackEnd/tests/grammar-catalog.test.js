import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import { MAX_GRAMMAR_PER_LESSON, markerOf, planLessonGrammar } from '../scripts/grammar-catalog.js';

const grammar = (id, level, title, extra = {}) => ({ _id: id, level, title, ...extra });
const lesson = (id, level, order, lines, extra = {}) => ({
  _id: id,
  level,
  order,
  title: `Bài ${id}`,
  videos: [{ kind: 'scene', transcript: lines.map((text_ja) => ({ speaker_ja: '王', text_ja })) }],
  ...extra,
});

test('dữ liệu ngữ pháp N5–N4 đủ trường bắt buộc, mỗi mẫu 2–10 ví dụ có nghĩa', () => {
  for (const file of ['grammar-n5.json', 'grammar-n4.json']) {
    const rows = JSON.parse(readFileSync(new URL(`../data/content/${file}`, import.meta.url), 'utf8'));
    for (const row of rows) {
      assert.ok(row.title && row.structure && row.meaning && row.usage, row.title);
      assert.ok(['N5', 'N4'].includes(row.level), row.title);
      assert.ok(row.examples.length >= 2 && row.examples.length <= 10, row.title);
      for (const example of row.examples) assert.ok(example.sentence && example.meaning, row.title);
    }
  }
});

test('mỗi mẫu trong file dữ liệu đều có dấu hiệu nhận biết, trừ những mẫu cố ý không tự gắn', () => {
  const rows = ['grammar-n5.json', 'grammar-n4.json'].flatMap((file) =>
    JSON.parse(readFileSync(new URL(`../data/content/${file}`, import.meta.url), 'utf8')),
  );
  const manual = rows.filter((row) => !markerOf(row)).map((row) => row.title);
  assert.deepEqual(manual, ['も', 'と (và / cùng với)', 'Tính từ đuôi な', 'Thể thường (普通形)']);
});

test('gắn mẫu có trong lời thoại, không khó hơn cấp bài; mẫu hiếm xếp trước', () => {
  const grammars = [
    grammar('g1', 'N5', '〜てから'),
    grammar('g2', 'N5', 'です / だ'),
    grammar('g3', 'N4', '〜たら'),
    grammar('g4', 'N5', 'は (wa)'),
  ];
  const lessons = [
    lesson('l1', 'N5', 1, ['これは本です。', '手を洗ってから、食べます。', '着いたら電話します。']),
    lesson('l2', 'N5', 2, ['学生です。']),
    lesson('l3', 'N4', 1, ['雨が降ったら、休みです。']),
  ];

  const { lessons: plans, grammarLessons } = planLessonGrammar({ lessons, grammars });

  assert.deepEqual(plans.map((p) => [p.id, p.grammarIds]), [
    ['l1', ['g1', 'g2']],
    ['l2', ['g2']],
    ['l3', ['g3', 'g2']],
  ]);
  assert.deepEqual(grammarLessons, [
    { id: 'g1', lessonId: 'l1' },
    { id: 'g2', lessonId: 'l1' },
    { id: 'g3', lessonId: 'l3' },
  ]);
});

test('chỉ dò trên lời nhân vật: bỏ video ôn tập và lời người dẫn', () => {
  const grammars = [grammar('g1', 'N5', '〜てから'), grammar('g2', 'N5', '〜前に')];
  const { lessons: plans } = planLessonGrammar({
    grammars,
    lessons: [{
      _id: 'l1', level: 'N5', order: 1, title: 'Bài',
      videos: [
        { kind: 'scene', transcript: [{ speaker_ja: 'ナレーター', text_ja: '手を洗ってから食べます。' }, { speaker_ja: '王', text_ja: '名前は王です。' }] },
        { kind: 'review', transcript: [{ speaker_ja: '王', text_ja: '寝る前に歯を磨きます。' }] },
      ],
    }],
  });
  assert.deepEqual(plans, [], '名前 không phải 〜前に; câu của người dẫn và video ôn tập không tính');
});

test('bài đã có ngữ pháp và mẫu đã có bài gốc thì giữ nguyên; tối đa 6 mẫu một bài', () => {
  const grammars = Array.from({ length: 9 }, (_, i) => grammar(`g${i}`, 'N5', ['です / だ', '〜てから', '〜前に', 'から〜まで', '〜ませんか', '〜ましょう / 〜ましょうか', '〜でしょう', '〜と思います', 'など'][i]));
  grammars[0].lesson_id = 'old';
  const text = ['です。', '洗ってから。', '寝る前に。', '九時から五時まで。', '行きませんか。', '行きましょう。', '雨でしょう。', 'と思います。'];
  const { lessons: plans, grammarLessons } = planLessonGrammar({
    lessons: [lesson('l1', 'N5', 1, text), lesson('l2', 'N5', 2, text, { grammars: ['gX'] })],
    grammars,
  });

  assert.equal(plans.length, 1);
  assert.equal(plans[0].grammarIds.length, MAX_GRAMMAR_PER_LESSON);
  assert.ok(!grammarLessons.some((g) => g.id === 'g0'));
});
