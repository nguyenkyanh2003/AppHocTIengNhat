import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import { buildMockExam, validateMockExam } from '../scripts/jlpt-mock.js';

const question = (answer = 0) => ({
  mondai: 1,
  question_text: '【天気】',
  choices: ['てんき', 'でんき', 'てんぎ', 'でんぎ'],
  correct_answer: answer,
  explanation: 'thời tiết',
});

test('đề được tính điểm: câu đơn 1, câu trong nhóm 2, đỗ từ 60%', () => {
  const exam = buildMockExam({
    title: 'Đề N5',
    level: 'N5',
    time_limit: 30,
    sections: {
      moji_goi: [question(), question(1)],
      bunpou: [question(2)],
      dokkai: [{ mondai: 4, group_content: '…', questions: [question(3), question()] }],
    },
  });
  assert.deepEqual(exam.sections.moji_goi.map((q) => q.score), [1, 1]);
  assert.deepEqual(exam.sections.dokkai[0].questions.map((q) => [q.score, q.mondai]), [[2, 4], [2, 4]]);
  assert.deepEqual(exam.sections.choukai, []);
  assert.equal(exam.total_score, 7);
  assert.equal(exam.pass_score, 5);
  assert.equal(exam.is_published, true);
});

test('bắt lỗi đề: thiếu lựa chọn, lựa chọn trùng, đáp án ngoài 0–3, thiếu giải thích', () => {
  const problems = validateMockExam({
    title: 'Đề N4',
    level: 'N4',
    sections: {
      moji_goi: [{ ...question(), choices: ['a', 'b', 'c'] }, { ...question(), choices: ['a', 'a', 'b', 'c'] }],
      bunpou: [{ ...question(), correct_answer: 4 }, { ...question(), explanation: '' }],
      dokkai: [{ mondai: 4, questions: [] }],
    },
  });
  assert.equal(problems.length, 5);
});

test('câu nghe được có ba phương án như đề thật, các phần khác thì không', () => {
  const three = { ...question(), choices: ['1', '2', '3'] };
  const raw = (sections) => ({ title: 'Đề N5', level: 'N5', sections });
  assert.deepEqual(validateMockExam(raw({ choukai: [{ mondai: 3, questions: [three] }] })), []);
  assert.equal(validateMockExam(raw({ dokkai: [{ mondai: 4, questions: [three] }] })).length, 1);
  const outOfRange = { ...three, correct_answer: 3 };
  assert.equal(validateMockExam(raw({ choukai: [{ mondai: 3, questions: [outOfRange] }] })).length, 1);
});

test('năm đề soạn sẵn N5–N1 hợp lệ, mỗi đề một cấp, đáp án không dồn vào một vị trí', () => {
  const levels = ['N5', 'N4', 'N3', 'N2', 'N1'];
  for (const level of levels) {
    const raw = JSON.parse(readFileSync(new URL(`../data/content/jlpt-mock-${level.toLowerCase()}.json`, import.meta.url), 'utf8'));
    assert.equal(raw.level, level);
    assert.deepEqual(validateMockExam(raw), [], level);
    const exam = buildMockExam(raw);
    const answers = [
      ...exam.sections.moji_goi,
      ...exam.sections.bunpou,
      ...exam.sections.dokkai.flatMap((group) => group.questions),
    ].map((q) => q.correct_answer);
    for (const position of [0, 1, 2, 3]) {
      assert.ok(answers.filter((a) => a === position).length >= 3, `${level}: đáp án ${position + 1} quá ít`);
    }
    assert.ok(exam.total_score >= 30, `${level}: đề quá ngắn`);
  }
});
