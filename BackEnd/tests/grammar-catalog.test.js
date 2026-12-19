import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';

import { MAX_GRAMMAR_PER_LESSON, markerOf, planGrammarRenames, planLessonGrammar } from '../scripts/grammar-catalog.js';

const GRAMMAR_FILES = { 'grammar-n5.json': 'N5', 'grammar-n4.json': 'N4', 'grammar-n3.json': 'N3' };
const readContent = (file) => JSON.parse(readFileSync(new URL(`../data/content/${file}`, import.meta.url), 'utf8'));

const grammar = (id, level, title, extra = {}) => ({ _id: id, level, title, ...extra });
const lesson = (id, level, order, lines, extra = {}) => ({
  _id: id,
  level,
  order,
  title: `Bài ${id}`,
  videos: [{ kind: 'scene', transcript: lines.map((text_ja) => ({ speaker_ja: '王', text_ja })) }],
  ...extra,
});

test('dữ liệu ngữ pháp N5–N3 đủ trường bắt buộc, đúng cấp của file, mỗi mẫu 2–10 ví dụ có nghĩa', () => {
  for (const [file, level] of Object.entries(GRAMMAR_FILES)) {
    const rows = readContent(file);
    assert.equal(new Set(rows.map((row) => row.title)).size, rows.length, `${file} có tiêu đề trùng`);
    for (const row of rows) {
      assert.ok(row.title && row.structure && row.meaning && row.usage, row.title);
      assert.equal(row.level, level, row.title);
      assert.ok(row.examples.length >= 2 && row.examples.length <= 10, row.title);
      for (const example of row.examples) assert.ok(example.sentence && example.meaning, row.title);
    }
  }
});

test('mỗi mẫu trong file dữ liệu đều có dấu hiệu nhận biết, trừ những mẫu cố ý không tự gắn', () => {
  const rows = Object.keys(GRAMMAR_FILES).flatMap(readContent);
  const manual = rows.filter((row) => !markerOf(row)).map((row) => row.title);
  assert.deepEqual(manual, ['も', 'と (và / cùng với)', 'Tính từ đuôi な', 'Thể thường (普通形)']);
});

test('đổi tên tám mẫu cũ: tên mới bắt đầu bằng 〜, vẫn có dấu hiệu nhận biết', () => {
  const old = [
    grammar('a', 'N4', 'てform + いる'),
    grammar('b', 'N4', 'ことができる'),
    grammar('c', 'N3', 'ようにする'),
    grammar('d', 'N5', '〜てから'),
  ];
  const plans = planGrammarRenames(old);

  assert.deepEqual(plans.map(({ id, to }) => [id, to.level, to.title]), [
    ['a', 'N5', '〜ています'],
    ['b', 'N5', '〜ことができます'],
    ['c', 'N3', '〜ようにする'],
  ]);
  for (const { to } of plans) assert.ok(markerOf(to), to.title);
});

test('chạy lại lần hai hoặc tên mới đã có bản ghi khác thì không đổi gì', () => {
  assert.deepEqual(planGrammarRenames([grammar('a', 'N5', '〜ています')]), []);
  assert.deepEqual(planGrammarRenames([grammar('a', 'N4', 'てform + いる'), grammar('b', 'N5', '〜ています')]), []);
});

test('không tên mẫu nào lẫn chữ "form"', () => {
  const titles = Object.keys(GRAMMAR_FILES).flatMap(readContent).map((row) => row.title);
  const seed = readFileSync(new URL('../scripts/seed-grammar.js', import.meta.url), 'utf8');
  for (const [, title] of seed.matchAll(/^ {4}title: '(.+)',$/gm)) titles.push(title);
  assert.ok(titles.length > 110, `chỉ đọc được ${titles.length} tên`);
  assert.deepEqual(titles.filter((title) => /form/i.test(title)), []);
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

test('bài đúng cấp xếp mẫu cùng cấp trước; --relink xếp lại bài đã có ngữ pháp của cấp đó', () => {
  const grammars = [grammar('g1', 'N4', '〜たら'), grammar('g2', 'N3', '〜たびに'), grammar('g3', 'N4', '〜ので')];
  const n3 = lesson('l1', 'N3', 1, ['雨が降ったら、休みです。', '聞くたびに心配です。', '寒いので、帰ります。'], { grammars: ['old'] });
  const n4 = lesson('l2', 'N4', 1, ['着いたら電話します。'], { grammars: ['old'] });

  assert.deepEqual(planLessonGrammar({ lessons: [n3, n4], grammars }).lessons, [], 'không có --relink thì bài đã có ngữ pháp giữ nguyên');

  const { lessons: plans } = planLessonGrammar({ lessons: [n3, n4], grammars, relinkLevels: ['N3'] });
  assert.deepEqual(plans.map((p) => [p.id, p.relinked, p.grammarIds]), [['l1', true, ['g2', 'g3', 'g1']]]);
});

test('dấu hiệu N3 không nhận nhầm động từ: 落として, 見せていただく, thể て của 行って', () => {
  const n3 = Object.fromEntries(readContent('grammar-n3.json').map((row) => [row.title, markerOf(row)]));
  assert.equal(n3['〜として'].test('ブレーカーを落としてください。'), false);
  assert.equal(n3['〜として'].test('手数料として、1ヶ月分をいただきます。'), true);
  assert.equal(n3['〜させていただく'].test('保険証を見せていただけますか。'), false);
  assert.equal(n3['〜させていただく'].test('ご連絡させていただきました。'), true);
  assert.equal(n3['〜って (trích dẫn, nêu chủ đề – văn nói)'].test('駅まで行って、電車に乗ります。'), false);
  assert.equal(n3['〜って (trích dẫn, nêu chủ đề – văn nói)'].test('就職先が決まったんだって？'), true);
});

test('mỗi bài tình huống N3 có lời thoại gắn được ít nhất 3 mẫu ngữ pháp N3', () => {
  const dir = new URL('../data/lesson-videos/', import.meta.url);
  const files = readdirSync(dir).filter((file) => /^n3-.*\.json$/.test(file)).sort();
  assert.ok(files.length >= 9, 'thiếu manifest bài N3');
  const grammars = Object.keys(GRAMMAR_FILES).flatMap(readContent).map((row) => ({ ...row, _id: `${row.level}:${row.title}` }));
  const lessons = files.map((file, index) => ({
    _id: file,
    title: file,
    level: 'N3',
    order: index + 1,
    grammars: ['old'],
    videos: JSON.parse(readFileSync(new URL(file, dir), 'utf8')).videos,
  }));

  const { lessons: plans } = planLessonGrammar({ lessons, grammars, relinkLevels: ['N3'] });

  assert.equal(plans.length, files.length);
  for (const plan of plans) {
    const own = plan.grammarIds.filter((id) => id.startsWith('N3:'));
    assert.ok(own.length >= 3, `${plan.id}: chỉ có ${own.length} mẫu N3`);
    assert.ok(plan.grammarIds.length <= MAX_GRAMMAR_PER_LESSON, plan.id);
  }
});
