import assert from 'node:assert/strict';
import test from 'node:test';

import { JLPT_LEVELS, rawMaxBySection, scaleJlptScore } from '../src/modules/jlpt/jlpt-scale.js';

const singles = (count, score = 1) => Array.from({ length: count }, () => ({ score }));
const group = (count, score = 2) => ({ questions: singles(count, score) });

/** Đề có điểm thô tối đa: Từ vựng 30, Ngữ pháp 30, Đọc 60, Nghe 60. */
const FULL = {
  moji_goi: singles(30),
  bunpou: singles(30),
  dokkai: [group(10), group(20)],
  choukai: [group(30)],
};

const NO_LISTENING = { ...FULL, choukai: [] };

const partOf = (result, key) => result.parts.find((entry) => entry.key === key);

test('điểm đỗ và điểm sàn theo đúng bảng của kỳ thi thật', () => {
  assert.deepEqual(
    Object.fromEntries(Object.entries(JLPT_LEVELS).map(([level, rule]) => [level, rule.pass])),
    { N1: 100, N2: 90, N3: 95, N4: 90, N5: 80 },
  );
  for (const level of ['N1', 'N2', 'N3']) {
    assert.deepEqual(JLPT_LEVELS[level].parts.map((entry) => [entry.max, entry.min]), [[60, 19], [60, 19], [60, 19]]);
  }
  for (const level of ['N4', 'N5']) {
    assert.deepEqual(JLPT_LEVELS[level].parts.map((entry) => [entry.max, entry.min]), [[120, 38], [60, 19]]);
  }
});

test('điểm thô tối đa cộng điểm từng câu, câu không ghi điểm tính 1', () => {
  assert.deepEqual(rawMaxBySection({ ...FULL, bunpou: [{}, {}, { score: 3 }] }), {
    moji_goi: 30,
    bunpou: 5,
    dokkai: 60,
    choukai: 60,
  });
  assert.deepEqual(rawMaxBySection(undefined), { moji_goi: 0, bunpou: 0, dokkai: 0, choukai: 0 });
});

test('N3 quy tỉ lệ từng phần về 60 và đỗ khi đủ tổng lẫn điểm sàn', () => {
  const result = scaleJlptScore({
    level: 'N3',
    sections: FULL,
    sectionScores: { moji_goi: 20, bunpou: 20, dokkai: 40, choukai: 40 },
  });

  assert.equal(partOf(result, 'language').score, 40);
  assert.equal(partOf(result, 'reading').score, 40);
  assert.equal(partOf(result, 'listening').score, 40);
  assert.equal(result.total, 120);
  assert.equal(result.max, 180);
  assert.equal(result.pass_mark, 95);
  assert.equal(result.complete, true);
  assert.equal(result.passed, true);
});

test('đủ tổng điểm mà một phần dưới điểm sàn vẫn trượt', () => {
  const result = scaleJlptScore({
    level: 'N2',
    sections: FULL,
    sectionScores: { moji_goi: 30, bunpou: 30, dokkai: 60, choukai: 17 },
  });

  assert.equal(result.total, 60 + 60 + 17);
  assert.ok(result.total >= result.pass_mark);
  assert.equal(partOf(result, 'listening').reached_min, false);
  assert.equal(result.passed, false);
});

test('N5 gộp Kiến thức ngôn ngữ với Đọc hiểu thành một phần 120 điểm', () => {
  const result = scaleJlptScore({
    level: 'N5',
    sections: FULL,
    sectionScores: { moji_goi: 15, bunpou: 15, dokkai: 30, choukai: 20 },
  });

  assert.deepEqual(result.parts.map((entry) => [entry.key, entry.score, entry.max]), [
    ['language_reading', 60, 120],
    ['listening', 20, 60],
  ]);
  assert.equal(result.total, 80);
  assert.equal(result.pass_mark, 80);
  assert.equal(result.passed, true);
});

test('đề thiếu phần Nghe: thang và điểm đỗ co theo phần đang có, ghi rõ là chưa đủ', () => {
  const result = scaleJlptScore({
    level: 'N5',
    sections: NO_LISTENING,
    sectionScores: { moji_goi: 20, bunpou: 20, dokkai: 30 },
  });

  assert.equal(result.complete, false);
  assert.equal(result.max, 120);
  assert.equal(result.pass_mark, Math.ceil((80 * 120) / 180));
  assert.equal(partOf(result, 'listening').available, false);
  assert.equal(partOf(result, 'listening').score, null);
  assert.equal(result.total, 70);
  assert.equal(result.passed, true);
});

test('đề rỗng không bao giờ đỗ; điểm thô vượt trần không đẩy quá thang', () => {
  assert.equal(scaleJlptScore({ level: 'N3', sections: {}, sectionScores: {} }).passed, false);

  const over = scaleJlptScore({
    level: 'N3',
    sections: FULL,
    sectionScores: { moji_goi: 99, bunpou: 99, dokkai: 99, choukai: 99 },
  });
  assert.equal(over.total, 180);
});
