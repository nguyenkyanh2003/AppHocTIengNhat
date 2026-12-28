import assert from 'node:assert/strict';
import test from 'node:test';

import { exerciseAdminRepository as admin } from '../../src/modules/exercise/exercise-admin.repository.js';
import { exerciseSubmissionRepository as submission } from '../../src/modules/exercise/exercise-submission.repository.js';
import { exerciseRepository as exercises } from '../../src/modules/exercise/exercise.repository.js';
import { jlptSubmissionRepository } from '../../src/modules/jlpt/jlpt-submission.repository.js';
import { jlptRepository } from '../../src/modules/jlpt/jlpt.repository.js';
import { listeningRepository } from '../../src/modules/listening/listening.repository.js';
import { progressRepository as progress } from '../../src/modules/progress/progress.repository.js';
import { isDuplicateKeyError } from '../../src/shared/db/duplicate-key.js';
import * as tables from '../../src/shared/db/tables.js';
import { insert, makeExercise, makeLesson, makeUser, useDatabase } from './support.js';

const db = useDatabase();
const NONE = 'f'.repeat(24);
const NOW = new Date('2026-12-28T05:00:00Z');
const plain = (rows) => rows.map((row) => ({ ...row }));

const draft = (lesson, over = {}) => ({
  lesson_id: lesson._id, title: 'Bài kiểm tra', type: 'Từ vựng', level: 'N5', time_limit: 10, pass_score: 60, is_active: true,
  questions: [
    { content: 'Câu 1', explanation: 'vì', answers: [{ content: 'a', is_correct: true }, { content: 'b', is_correct: false }] },
    { content: 'Câu 2', answers: [{ content: 'c', is_correct: false }, { content: 'd', is_correct: true }] },
  ],
  ...over,
});
const answer = (question, picked = 0) => ({
  question_id: question._id, answer_id: question.answers[picked]._id, correct_answer_id: question.answers[0]._id, is_correct: picked === 0,
});
const submit = (user, exercise, over = {}) => submission.createResult({
  user_id: user._id, exercise_id: exercise._id, score: 50, correct_count: 1, total_questions: 2, time_spent: 30, is_passed: false, completed_at: NOW,
  user_answers: exercise.questions.map((question, index) => answer(question, index % 2)), ...over,
});

test('tạo bài tập kèm câu và đáp án đúng thứ tự; trùng tên trong một bài học không để lại câu mồ côi', async () => {
  const lesson = await makeLesson({ title: 'L' });
  const saved = await admin.create(draft(lesson));
  assert.deepEqual(saved.lesson_id, { _id: lesson._id, title: 'L', level: 'N5' });
  assert.deepEqual(saved.questions.map((question) => question.answers.map((item) => item.content)), [['a', 'b'], ['c', 'd']]);
  assert.equal(saved.questions[0].explanation, 'vì');
  await assert.rejects(admin.create(draft(lesson)), (error) => isDuplicateKeyError(error));
  assert.equal((await db()('exercise_questions')).length, 2);
});

test('sửa câu hỏi giữ mã câu gửi lại, xoá câu bị bỏ, không nhận mã của bài khác', async () => {
  const [lesson, other] = [await makeLesson(), await makeExercise()];
  const user = await makeUser();
  const saved = await admin.create(draft(lesson));
  await submit(user, saved);
  const [first, second] = saved.questions;
  const updated = await admin.updateById({ id: saved._id, set: { questions: [
    { ...second, content: 'Câu 2 mới' },
    { _id: other.questions[0]._id, content: 'Câu lạ', answers: [{ _id: first.answers[0]._id, content: 'x', is_correct: true }] },
  ] } });
  assert.equal(updated.questions[0]._id, second._id);
  assert.equal(updated.questions[0].content, 'Câu 2 mới');
  assert.deepEqual(updated.questions[0].answers.map((item) => item._id), second.answers.map((item) => item._id));
  assert.notEqual(updated.questions[1]._id, other.questions[0]._id);
  assert.equal((await submission.findExercise(other._id)).questions[0].content, 'Câu 1');

  const [result] = await exercises.findHistoryPage({ userId: user._id, skip: 0, limit: 5 });
  assert.deepEqual(result.user_answers.map((item) => item.question_id), [null, second._id]);
  assert.deepEqual(result.user_answers.map((item) => item.is_correct), [true, false]);
  assert.equal(await admin.updateById({ id: NONE, set: { title: 'x' } }), null);
});

test('danh sách quản trị thấy bài ẩn, đếm số câu, lọc theo tên; bài đã có người nộp thì khoá ngoại chặn xoá', async () => {
  const [shown, hidden] = [await makeExercise({ title: 'Bài mở', count: 3 }), await makeExercise({ title: 'Bài ẩn', is_active: false })];
  const page = await admin.findPage({ filter: {}, skip: 0, limit: 10 });
  assert.deepEqual(page.map((item) => [item._id, item.question_count]), [[hidden._id, 2], [shown._id, 3]]);
  assert.equal('questions' in page[0], false);
  assert.equal(await admin.count({ search: 'ẨN', is_active: false }), 1);
  await submit(await makeUser(), shown, { user_answers: [] });
  assert.equal(await admin.hasResults(shown._id), true);
  await assert.rejects(admin.deleteById(shown._id), { errno: 1451 });
  assert.equal(await admin.deleteById(hidden._id), true);
});

test('người học: chỉ thấy bài đang mở, không kèm câu hỏi trong danh sách; chi tiết kèm bài học', async () => {
  const lesson = await makeLesson({ title: 'L' });
  const shown = await makeExercise({ lesson });
  const hidden = await makeExercise({ lesson, is_active: false });
  const list = await exercises.findActive({ lesson_id: lesson._id });
  assert.deepEqual(list.map((item) => [item._id, item.question_count, 'questions' in item]), [[shown._id, 2, false]]);
  const detail = await exercises.findActiveById(shown._id);
  assert.deepEqual([detail.lesson_id.title, detail.questions.length], ['L', 2]);
  assert.equal(await exercises.findActiveById(hidden._id), null);
  await submission.incrementAttempts(shown._id);
  assert.equal((await submission.findExercise(shown._id)).total_attempts, 1);
});

test('kết quả: chỉ của chính mình, mới nhất trước, xem lại kèm đề', async () => {
  const [user, other, exercise] = [await makeUser(), await makeUser(), await makeExercise()];
  const old = await submit(user, exercise, { completed_at: new Date('2026-12-01') });
  const recent = await submit(user, exercise);
  assert.deepEqual((await exercises.findHistoryPage({ userId: user._id, skip: 0, limit: 5 })).map((item) => item._id), [recent._id, old._id]);
  assert.equal(await exercises.countHistory(user._id), 2);
  assert.equal(await exercises.findResult({ id: old._id, userId: other._id }), null);
  const review = await exercises.findResult({ id: old._id, userId: user._id });
  assert.deepEqual([review.exercise_id.title, review.exercise_id.questions.length, review.user_answers.length], [exercise.title, 2, 2]);
});

// ------------------------------------------------------------------- JLPT

let examNumber = 0;
const makeExam = async (over = {}) => {
  examNumber += 1;
  const exam = await insert(tables.jlptExams, { title: `Đề ${examNumber}`, level: 'N5', time_limit: 60, pass_score: 80, total_score: 180, is_published: true, ...over });
  const question = (section, position, extra) => insert(tables.jlptQuestions, {
    exam: exam._id, section, position, mondai: 1, question_text: `${section} ${position}`, choices: ['1', '2'], correct_answer: 0, score: 1, ...extra,
  });
  await question('moji_goi', 1);
  await question('moji_goi', 0);
  const group = await insert(tables.jlptQuestionGroups, { exam: exam._id, section: 'dokkai', position: 0, mondai: 4, group_content: 'đoạn văn' });
  await question('dokkai', 0, { group: group._id });
  return exam;
};

test('đề JLPT dựng lại đủ bốn phần, câu đúng thứ tự, câu đọc nằm trong nhóm', async () => {
  const exam = await makeExam();
  const { sections } = await jlptRepository.findPublished(exam._id);
  assert.deepEqual(sections.moji_goi.map((question) => question.question_text), ['moji_goi 0', 'moji_goi 1']);
  assert.deepEqual([sections.bunpou, sections.choukai], [[], []]);
  assert.equal(sections.dokkai[0].group_content, 'đoạn văn');
  assert.equal(sections.dokkai[0].questions[0].question_text, 'dokkai 0');
  assert.deepEqual(Object.keys((await jlptRepository.findPracticeSections({ type: 'dokkai', level: 'N5' }))[0].sections), ['dokkai']);
});

test('danh sách đề: N5 trước, trong cấp đề mới trước, bỏ đề chưa xuất bản', async () => {
  const [n1, old, recent] = [await makeExam({ level: 'N1', year: 2030 }), await makeExam({ year: 2017 }), await makeExam({ year: 2024, month: 7 })];
  await makeExam({ is_published: false });
  assert.deepEqual((await jlptRepository.findPublishedPage({ filter: {}, skip: 0, limit: 9 })).map((exam) => exam._id), [recent._id, old._id, n1._id]);
  assert.equal(await jlptRepository.countPublished({ level: 'N5' }), 2);
});

test('nộp lại một đề ghi đè kết quả cũ; đề gần nhất tính theo lần nộp cuối', async () => {
  const [user, a, b] = [await makeUser(), await makeExam({ title: 'A' }), await makeExam({ title: 'B' })];
  const save = (exam, score) => jlptSubmissionRepository.saveHistory({ userId: user._id, examId: exam._id, patch: {
    score, max_score: 180, section_scores: { moji_goi: score, bunpou: 0, dokkai: 0, choukai: 0 }, is_passed: false, duration: 60, user_answers: [], taken_at: NOW,
  } });
  await save(a, 1);
  await save(b, 2);
  await new Promise((resolve) => { setTimeout(resolve, 5); });
  await save(a, 9);
  const latest = await progress.findLatestJlptResult(user._id);
  assert.deepEqual([latest.exam.title, latest.exam.level, latest.section_scores.moji_goi, latest.exam.sections.moji_goi.length], ['A', 'N5', 9, 2]);
  assert.equal((await jlptRepository.findLatestResults({ userId: user._id, examIds: [a._id, b._id] })).length, 2);
  assert.equal(await jlptRepository.hasResult({ userId: user._id, examId: a._id }), true);
  assert.equal(await progress.findLatestJlptResult(NONE), null);
});

test('luyện nghe: điểm cao nhất, số lượt và đã đạt theo từng bài', async () => {
  const user = await makeUser();
  const add = (score, passed) => listeningRepository.createResult({
    user_id: user._id, track_id: 'x05-1', book: 'starter', lesson: 5, score, correct_count: 1, total_questions: 2, passed, completed_at: NOW,
  });
  await add(100, true);
  await add(50, false);
  assert.deepEqual(await listeningRepository.progressByTrack(user._id), [{ _id: 'x05-1', best_score: 100, passed: true, attempts: 2 }]);
});

// ------------------------------------------------------- thống kê học tập

test('thống kê của một người: tổng giây, theo cấp N5 trước, theo loại bài tập', async () => {
  const [user, fresh] = [await makeUser(), await makeUser()];
  const [words, grammar] = [await makeExercise({ type: 'Từ vựng' }), await makeExercise({ type: 'Ngữ pháp' })];
  await submit(user, words, { score: 100, is_passed: true });
  await submit(user, words, { score: 55, time_spent: 12 });
  await submit(user, grammar);
  for (const [level, is_completed] of [['N4', false], ['N5', true], ['N5', false]]) {
    await insert(tables.lessonProgress, {
      user: user._id, lesson: (await makeLesson({ level }))._id, is_completed, last_studied_at: NOW, completed_at: is_completed ? NOW : null,
    });
  }
  assert.equal(await progress.sumExerciseSeconds(user._id), 72);
  assert.equal(await progress.sumExerciseSeconds(fresh._id), 0);
  assert.deepEqual(plain(await progress.lessonsByLevel(user._id)), [
    { _id: 'N5', completed: 1, in_progress: 1 }, { _id: 'N4', completed: 0, in_progress: 1 },
  ]);
  assert.deepEqual(plain(await progress.exercisesByType(user._id)), [
    { _id: 'Ngữ pháp', count: 1, average_score: 50, passed: 0 }, { _id: 'Từ vựng', count: 2, average_score: 77.5, passed: 1 },
  ]);
  const range = { userId: user._id, from: NOW, to: new Date(NOW.getTime() + 1) };
  assert.equal((await progress.findExerciseResultsBetween(range)).length, 3);
  assert.equal((await progress.findExerciseResultsBetween({ ...range, from: range.to })).length, 0);
  assert.equal((await progress.findLessonsCompletedBetween(range)).length, 1);
  assert.equal((await progress.findLessonsStudiedBetween(range)).length, 3);
});

test('thống kê quản trị chia ngày theo giờ Việt Nam', async () => {
  const since = new Date('2026-12-26T17:00:00Z');
  const login = (time) => makeUser({ TrinhDo: 'N4', createdAt: new Date('2026-01-01'), LanDangNhapCuoi: new Date(time) });
  const user = await login('2026-12-27T16:59:00Z');
  await login('2026-12-27T17:00:00Z');
  await login('2026-12-01T00:00:00Z');
  await makeUser({ createdAt: new Date('2026-12-27T18:00:00Z') });
  const exam = await makeExam();
  await insert(tables.jlptResults, { user: user._id, exam: exam._id, score: 1, is_passed: false, duration: 90, taken_at: NOW });

  const byDay = (rows) => Object.fromEntries(rows.map((row) => [row._id, row.value]));
  assert.deepEqual(byDay(await progress.dailyActiveUsers({ since })), { '2026-12-27': 1, '2026-12-28': 1 });
  assert.deepEqual(byDay(await progress.dailyRegistrations({ since })), { '2026-12-28': 1 });
  assert.deepEqual(byDay(await progress.dailyExamMinutes({ since })), { '2026-12-28': 1.5 });
  assert.deepEqual(await progress.dailyLessonsCompleted({ since }), []);
  assert.equal(await progress.sumExamSecondsSince({ since }), 90);
  assert.equal(await progress.countUsers(), 4);
  assert.equal(await progress.countUsersActiveSince({ since }), 2);
  assert.equal(await progress.countLessonsCompletedSince({ since }), 0);
  assert.deepEqual(plain(await progress.levelDistribution()), [{ _id: 'N4', value: 3 }, { _id: 'N5', value: 1 }]);
});
