import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import { audioFilesOf, linkExamAudio } from '../scripts/jlpt-audio.js';
import { buildMockExam, validateMockExam } from '../scripts/jlpt-mock.js';
import { scaleJlptScore } from '../src/modules/jlpt/jlpt-scale.js';
import { jlptExams, jlptQuestionGroups, jlptQuestions } from '../src/shared/db/tables.js';
import { problemsWriting } from './schema-rules.js';

const raw = JSON.parse(readFileSync(new URL('../data/content/jlpt-n5-2024-07.json', import.meta.url), 'utf8'));
const listening = raw.sections.choukai;

test('đề N5 7/2024 hợp lệ, đủ số câu từng phần của đề giấy và file nghe', () => {
  assert.deepEqual(validateMockExam(raw), []);
  assert.equal(raw.sections.moji_goi.length, 21);
  assert.equal(raw.sections.bunpou.length, 17);
  assert.equal(raw.sections.dokkai.flatMap((group) => group.questions).length, 5);
  assert.deepEqual(listening.map((group) => group.questions.length), [7, 6, 5, 6]);
});

test('đề ghi được vào ba bảng, kể cả câu nghe ba phương án', () => {
  const { sections, ...exam } = buildMockExam(linkExamAudio(raw, '/uploads/DeThi/n5'));
  assert.deepEqual(problemsWriting(jlptExams, exam), []);
  assert.equal(exam.year, 2024);
  assert.equal(exam.month, 7);

  const at = { exam: 'x'.repeat(24), position: 0 };
  for (const [section, items] of Object.entries(sections)) {
    for (const { questions, ...item } of items) {
      if (questions) assert.deepEqual(problemsWriting(jlptQuestionGroups, { ...item, ...at, section }), []);
      for (const question of questions ?? [item]) assert.deepEqual(problemsWriting(jlptQuestions, { ...question, ...at, section }), []);
    }
  }
  assert.equal(sections.choukai[2].questions[0].choices.length, 3);
});

test('câu hai hoặc năm phương án bị từ chối', () => {
  for (const choices of [['a', 'b'], ['a', 'b', 'c', 'd', 'e']]) {
    const exam = { ...raw, sections: { moji_goi: [{ mondai: 1, question_text: 'x', choices, correct_answer: 0, explanation: 'x' }] } };
    assert.deepEqual(validateMockExam(exam), ['moji_goi[0]: cần đúng 4 lựa chọn']);
  }
});

test('đủ phần Nghe nên chấm trọn thang 180 của N5', () => {
  const exam = buildMockExam(raw);
  const scale = scaleJlptScore({ level: exam.level, sections: exam.sections });
  assert.equal(scale.complete, true);
  assert.equal(scale.max, 180);
  assert.equal(scale.pass_mark, 80);
});

test('mỗi câu nghe có đoạn riêng, cả phần có một file chung; tên file đổi thành đường dẫn công khai', () => {
  const files = audioFilesOf(raw);
  assert.equal(files.length, 25);
  assert.ok(files.includes('n5-2017-07-nghe.mp3') && files.includes('n5-2017-07-m4-q6.mp3'));

  const linked = linkExamAudio(raw, '/uploads/DeThi/n5');
  assert.equal(linked.sections.choukai[0].group_audio, '/uploads/DeThi/n5/n5-2017-07-nghe.mp3');
  assert.equal(linked.sections.choukai[1].questions[2].audio, '/uploads/DeThi/n5/n5-2017-07-m2-q3.mp3');
  assert.equal(raw.sections.choukai[0].group_audio, 'n5-2017-07-nghe', 'không sửa dữ liệu gốc');
});
