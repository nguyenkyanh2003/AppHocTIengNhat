import assert from 'node:assert/strict';
import test from 'node:test';

import { convert } from '../scripts/mongo-to-mysql.js';

const id = (n) => n.toString(16).padStart(24, '6');
/** Giống ObjectId của driver: chỉ cần `toHexString`. */
const oid = (n) => ({ toHexString: () => id(n) });
const at = new Date('2026-12-01T00:00:00Z');
const user = { _id: oid(1), TenDangNhap: 'a', HoTen: 'A', Email: 'a@x.vn', NgayTao: at, settings: { theme: 'dark' }, DiemTichLuy: 5 };

test('cài đặt lồng nhau thành cột phẳng, bộ đếm cũ không chuyển', () => {
  const [row] = convert({ users: [user] }).rows.get('users');
  assert.equal(row.id, id(1));
  assert.equal(row.theme, 'dark');
  assert.equal(row.created_at, at);
  assert.equal(Object.keys(row).some((column) => /diem/i.test(column)), false);
});

test('bài học tách thành video và bảng nối theo đúng thứ tự, bỏ liên kết hỏng và lặp', () => {
  const { rows, skipped } = convert({
    lessons: [{ _id: oid(2), title: 'Bài 1', videos: [{ title: 'v', url: 'u' }], vocabularies: [oid(4), oid(3), oid(4), oid(9)] }],
    vocabularies: [{ _id: oid(3), word: 'b' }, { _id: oid(4), word: 'a', examples: [{ _id: oid(5), sentence: 's' }] }],
  });
  assert.deepEqual(rows.get('lesson_vocabularies'), [
    { lesson_id: id(2), vocabulary_id: id(4), position: 0 },
    { lesson_id: id(2), vocabulary_id: id(3), position: 1 },
  ]);
  assert.equal(rows.get('lesson_videos')[0].lesson_id, id(2));
  assert.equal(rows.get('vocabularies')[1].examples, JSON.stringify([{ _id: id(5), sentence: 's' }]));
  assert.equal(skipped.length, 1);
});

test('đề JLPT: câu trong nhóm đánh số liên tục trong cả phần thi', () => {
  const question = (text) => ({ mondai: 1, question_text: text, choices: ['1', '2', '3'], correct_answer: 0 });
  const { rows } = convert({ jlpts: [{ _id: oid(2), title: 'đề', sections: {
    moji_goi: [question('a')],
    dokkai: [{ mondai: 4, questions: [question('b')] }, { mondai: 5, questions: [question('c'), question('d')] }],
  } }] });
  assert.deepEqual([...rows.keys()], ['jlpt_exams', 'jlpt_question_groups', 'jlpt_questions']);
  const [first, second] = rows.get('jlpt_question_groups');
  assert.deepEqual(rows.get('jlpt_questions').map((row) => [row.section, row.position, row.question_text, row.group_id]), [
    ['moji_goi', 0, 'a', undefined],
    ['dokkai', 0, 'b', first.id],
    ['dokkai', 1, 'c', second.id],
    ['dokkai', 2, 'd', second.id],
  ]);
});

test('thẻ ôn trỏ tới đúng cột của loại nội dung', () => {
  const card = (n, item_type) => ({ _id: oid(n), user: oid(1), item_type, item_id: oid(50), next_review: at });
  const { rows } = convert({ users: [user], srsprogresses: [card(2, 'Vocabulary'), card(3, 'ExerciseQuestion')] });
  const [vocabulary, question] = rows.get('srs_cards');
  assert.equal(vocabulary.vocabulary_id, id(50));
  assert.equal(question.question_id, id(50));
  assert.equal('vocabulary_id' in question, false);
});

test('câu hỏi đã xoá: giữ dòng trả lời, bỏ liên kết', () => {
  const { rows } = convert({
    users: [user],
    exerciseresults: [{ _id: oid(2), user_id: oid(1), exercise_id: oid(3), createdAt: at, user_answers: [{ question_id: oid(8), answer_id: oid(9), is_correct: true }] }],
  });
  const [answer] = rows.get('exercise_result_answers');
  assert.equal('question_id' in answer, false);
  assert.equal(answer.is_correct, true);
  assert.equal(rows.get('exercise_results')[0].completed_at, at);
});

test('phiên hết hạn và dữ liệu của người đã xoá không chuyển; bộ thẻ cha ghi trước bộ con', () => {
  const later = new Date(at.getTime() + 1);
  const { rows, skipped } = convert({
    users: [user],
    authsessions: [
      { _id: oid(2), user: oid(1), refresh_token_hash: 'x', expires_at: at },
      { _id: oid(3), user: oid(7), refresh_token_hash: 'y', expires_at: later },
    ],
    flashcarddecks: [{ _id: oid(4), user: oid(1), title: 'con', parent: oid(5) }, { _id: oid(5), user: oid(1), title: 'cha' }],
  }, at);
  assert.equal(rows.has('auth_sessions'), false);
  assert.equal(skipped.length, 2);
  assert.deepEqual(rows.get('flashcard_decks').map((row) => row.title), ['cha', 'con']);
});
