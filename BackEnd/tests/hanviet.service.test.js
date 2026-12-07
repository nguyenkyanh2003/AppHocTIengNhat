import assert from 'node:assert/strict';
import test from 'node:test';

import { ApiError } from '../src/shared/http/api-error.js';
import { JLPT_LEVELS } from '../src/shared/http/schemas.js';
import {
  buildQuiz,
  CHOICES,
  shortMeaning,
  trapQuestion,
  trapsUpTo,
  wordQuestion,
} from '../src/modules/hanviet/hanviet-quiz.js';
import { HANVIET_TRAPS } from '../src/modules/hanviet/hanviet-traps.js';
import { createHanvietRepository, KANJI_COMPOUND } from '../src/modules/hanviet/hanviet.repository.js';
import { createHanvietService, FAMILY_LIMIT } from '../src/modules/hanviet/hanviet.service.js';

/** Nguồn "ngẫu nhiên" lặp lại được. */
const seeded = (seed = 7) => {
  let state = seed;
  return () => {
    state = (state * 1103515245 + 12345) % 2147483648;
    return state / 2147483648;
  };
};

const word = (id, text, hanviet, meaning, level = 'N5') => ({ _id: id, word: text, hiragana: 'よみ', hanviet, meaning, level });

const POOL = ['con mèo', 'trường học', 'bầu trời', 'ngọn núi', 'dòng sông', 'cái cây', 'mặt trời', 'điện thoại'];

test('danh sách bẫy: đủ trường, không trùng từ, cấp hợp lệ, nghĩa đoán khác nghĩa thật', () => {
  const words = new Set();
  for (const trap of HANVIET_TRAPS) {
    for (const field of ['word', 'reading', 'hanviet', 'literal', 'meaning', 'level']) {
      assert.ok(typeof trap[field] === 'string' && trap[field].trim() !== '', `${trap.word}: thiếu ${field}`);
    }
    assert.ok(JLPT_LEVELS.includes(trap.level), `${trap.word}: cấp ${trap.level}`);
    assert.notEqual(shortMeaning(trap.literal), shortMeaning(trap.meaning), trap.word);
    assert.equal(trap.hanviet, trap.hanviet.toUpperCase(), `${trap.word}: âm Hán Việt viết hoa như dữ liệu từ vựng`);
    assert.equal(trap.hanviet.split(' ').length, [...trap.word].length, `${trap.word}: mỗi chữ một âm`);
    assert.ok(!words.has(trap.word), `${trap.word} bị trùng`);
    words.add(trap.word);
  }
  assert.ok(HANVIET_TRAPS.length >= 40);
});

test('bẫy theo cấp: người học N4 gặp bẫy N5 và N4, chưa gặp N3', () => {
  const levels = new Set(trapsUpTo(HANVIET_TRAPS, 'N4').map((trap) => trap.level));
  assert.deepEqual([...levels].sort(), ['N4', 'N5']);
  assert.equal(trapsUpTo(HANVIET_TRAPS, 'N1').length, HANVIET_TRAPS.length);
});

test('câu thường: bốn nghĩa khác nhau, đáp án chỉ đúng nghĩa ngắn của từ', () => {
  const question = wordQuestion(word('v1', '学校', 'HỌC HIỆU', 'trường học; nhà trường'), POOL, seeded());

  assert.equal(question.choices.length, CHOICES);
  assert.equal(new Set(question.choices).size, CHOICES);
  assert.equal(question.choices[question.answer], 'Trường học');
  assert.equal(question.trap, false);
  assert.equal(question.explanation, 'HỌC HIỆU → trường học; nhà trường');
});

test('câu bẫy: nghĩa đoán theo Hán Việt luôn có mặt nhưng không phải đáp án', () => {
  const trap = HANVIET_TRAPS.find((item) => item.word === '勉強');
  const question = trapQuestion(trap, POOL, seeded(3));

  assert.equal(question.trap, true);
  assert.ok(question.choices.includes('Miễn cưỡng, không tự nguyện'));
  assert.equal(question.choices[question.answer], 'Học, học tập');
  assert.ok(question.choices.every((choice) => choice === choice.charAt(0).toLocaleUpperCase('vi') + choice.slice(1)));
  assert.match(question.explanation, /không phải “miễn cưỡng, không tự nguyện” mà là “học, học tập”/);
});

test('một lượt luyện: khoảng một phần tư là bẫy, không trùng từ, cấp quá ít từ thì bớt câu', () => {
  const words = POOL.map((meaning, index) => word(`v${index}`, `語${index}`, `NGỮ ${index}`, meaning));
  const traps = trapsUpTo(HANVIET_TRAPS, 'N5');

  const quiz = buildQuiz({ words, traps, pool: POOL, count: 8, random: seeded() });
  assert.equal(quiz.length, 8);
  assert.equal(quiz.filter((question) => question.trap).length, 2);
  assert.equal(new Set(quiz.map((question) => question.word)).size, 8);

  const tiny = buildQuiz({ words: words.slice(0, 2), traps: [], pool: POOL.slice(0, 2), count: 8, random: seeded() });
  assert.deepEqual(tiny, [], 'chỉ hai nghĩa thì không đủ bốn lựa chọn');
});

test('họ từ của một chữ: bỏ từ đã là bẫy, giới hạn số từ, kèm bẫy chứa chữ đó', async () => {
  const calls = [];
  const service = createHanvietService({
    repository: {
      findKanji: async (id) => ({ _id: id, character: '強', hanviet: 'CƯỜNG', meaning: 'mạnh' }),
      wordsContaining: async (args) => {
        calls.push(args);
        return [
          word('v1', '勉強', 'MIỄN CƯỠNG', 'học'),
          word('v3', '勉強します', 'MIỄN CƯỠNG', 'học'),
          word('v4', '強い人が好きですか', 'CƯỜNG NHÂN HẢO', 'Bạn thích người mạnh mẽ không?'),
          word('v5', '強大学', 'CƯỜNG ĐẠI HỌC', 'Tên trường đại học'),
          word('v2', '強い', 'CƯỜNG', 'mạnh'),
        ];
      },
    },
  });

  const family = await service.family('k1');

  assert.deepEqual(family.kanji, { id: 'k1', character: '強', hanviet: 'CƯỜNG', meaning: 'mạnh' });
  assert.deepEqual(family.words.map((item) => item.word), ['強い']);
  assert.deepEqual(family.words[0], { id: 'v2', word: '強い', reading: 'よみ', hanviet: 'CƯỜNG', meaning: 'mạnh', level: 'N5' });
  assert.deepEqual(family.traps.map((trap) => trap.word), ['勉強']);
  assert.deepEqual(calls, [{ character: '強', limit: FAMILY_LIMIT * 3 }]);
});

test('chữ không tồn tại thì 404', async () => {
  const service = createHanvietService({ repository: { findKanji: async () => null } });
  await assert.rejects(service.family('k1'), (error) => error instanceof ApiError && error.status === 404);
});

test('lượt luyện lấy từ của đúng cấp, dư ra để có nghĩa nhiễu', async () => {
  const calls = [];
  const words = POOL.map((meaning, index) => word(`v${index}`, `語${index}`, `NGỮ ${index}`, meaning, 'N3'));
  const service = createHanvietService({
    repository: { sampleWords: async (args) => { calls.push(args); return words; } },
    random: seeded(),
  });

  const quiz = await service.quiz({ level: 'N3', count: 5 });

  assert.deepEqual(calls, [{ level: 'N3', size: 35 }]);
  assert.equal(quiz.length, 5);
  assert.ok(quiz.every((question) => question.choices.length === CHOICES));
});

test('repository: tìm từ chứa chữ có thoát ký tự regex và chỉ lấy từ có Hán Việt', async () => {
  const calls = [];
  const query = {
    select: (fields) => { calls.push(['select', fields]); return query; },
    sort: (order) => { calls.push(['sort', order]); return query; },
    limit: (value) => { calls.push(['limit', value]); return query; },
    lean: async () => [],
  };
  const repository = createHanvietRepository({
    Kanji: {},
    Vocabulary: {
      find: (filter) => { calls.push(['find', filter]); return query; },
      aggregate: async (pipeline) => { calls.push(['aggregate', pipeline]); return []; },
    },
  });

  await repository.wordsContaining({ character: '+', limit: 3 });
  await repository.sampleWords({ level: 'N4', size: 10 });

  assert.deepEqual(calls.slice(0, 4), [
    ['find', { word: { $regex: '\\+' }, hanviet: { $nin: [null, ''] } }],
    ['select', 'word hiragana hanviet meaning level'],
    ['sort', { level: -1, _id: 1 }],
    ['limit', 3],
  ]);
  assert.deepEqual(calls[4][1].slice(0, 2), [
    { $match: { level: 'N4', word: { $regex: KANJI_COMPOUND }, hanviet: { $nin: [null, ''] } } },
    { $sample: { size: 10 } },
  ]);
});

test('trò đoán chỉ lấy từ ghép Hán tự: âm Hán Việt mới gợi được nghĩa', () => {
  for (const good of ['地下鉄', '合理的な', '学校', '人々']) assert.ok(KANJI_COMPOUND.test(good), good);
  for (const bad of ['何とか', '右', '湧く', '「お」菓子', 'テレビ']) assert.ok(!KANJI_COMPOUND.test(bad), bad);
  assert.ok(!KANJI_COMPOUND.source.includes('\\u'), 'MongoDB không hiểu cú pháp \\u của JavaScript');
});
