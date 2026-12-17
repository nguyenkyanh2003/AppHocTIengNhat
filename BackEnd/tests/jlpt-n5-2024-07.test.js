import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import JLPT from '../model/JLPT.js';
import { audioFilesOf, linkExamAudio } from '../scripts/jlpt-audio.js';
import { buildMockExam, validateMockExam } from '../scripts/jlpt-mock.js';
import { scaleJlptScore } from '../src/modules/jlpt/jlpt-scale.js';

const raw = JSON.parse(readFileSync(new URL('../data/content/jlpt-n5-2024-07.json', import.meta.url), 'utf8'));
const listening = raw.sections.choukai;

test('đề N5 7/2024 hợp lệ, đủ số câu từng phần của đề giấy và file nghe', () => {
  assert.deepEqual(validateMockExam(raw), []);
  assert.equal(raw.sections.moji_goi.length, 21);
  assert.equal(raw.sections.bunpou.length, 17);
  assert.equal(raw.sections.dokkai.flatMap((group) => group.questions).length, 5);
  assert.deepEqual(listening.map((group) => group.questions.length), [7, 6, 5, 6]);
});

test('đề ghi được vào model, kể cả câu nghe ba phương án', async () => {
  const exam = new JLPT(buildMockExam(linkExamAudio(raw, '/uploads/DeThi/n5')));
  await exam.validate();
  assert.equal(exam.year, 2024);
  assert.equal(exam.month, 7);
  assert.equal(exam.sections.choukai[2].questions[0].choices.length, 3);
});

test('model vẫn từ chối câu hai hoặc năm phương án', async () => {
  for (const choices of [['a', 'b'], ['a', 'b', 'c', 'd', 'e']]) {
    const exam = new JLPT({
      title: 'x',
      level: 'N5',
      sections: { moji_goi: [{ mondai: 1, question_text: 'x', choices, correct_answer: 0 }] },
    });
    await assert.rejects(exam.validate(), /choices/);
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
