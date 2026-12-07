import assert from 'node:assert/strict';
import test from 'node:test';

import { createAttemptSubmitter } from '../src/modules/streaks/attempt-submission.js';
import { createJlptSubmissionService } from '../src/modules/jlpt/jlpt-submission.service.js';
import { rewardFor } from '../src/modules/streaks/streak-policy.js';

const USER = 'u1';
const EXAM = '507f1f77bcf86cd799439011';
const ATTEMPT = '11111111-2222-4333-8444-555555555555';
const OTHER_ATTEMPT = '99999999-8888-4777-8666-555555555555';

const questions = (count, score) => Array.from({ length: count }, () => ({ score }));

/**
 * Đề N3 có điểm thô tối đa: Từ vựng 30, Ngữ pháp 30, Đọc 60, Nghe 60 — mỗi
 * phần của thang 180 tối đa 60, nên điểm quy đổi trùng điểm thô: Kiến thức
 * ngôn ngữ = Từ vựng + Ngữ pháp, Đọc và Nghe giữ nguyên số.
 */
const EXAM_DOC = {
  _id: EXAM,
  level: 'N3',
  is_published: true,
  is_active: true,
  pass_score: 90,
  time_limit: 105,
  sections: {
    moji_goi: questions(30, 1),
    bunpou: questions(30, 1),
    dokkai: [{ questions: questions(30, 2) }],
    choukai: [{ questions: questions(30, 2) }],
  },
};

const PASSING = { moji_goi: 20, bunpou: 20, dokkai: 40, choukai: 40 };

/** Điểm thô do server chấm; test điều khiển qua hàm chấm giả. */
const scorerFor = (sectionScores) => () => ({
  totalScore: Object.values(sectionScores).reduce((sum, score) => sum + score, 0),
  sectionScores,
  answerDetails: [
    { questionId: '507f1f77bcf86cd799439099', userChoice: 1, isCorrect: true, section: 'moji_goi', questionIndex: 0, groupIndex: 0 },
    { questionId: null, userChoice: 2, isCorrect: false, section: 'choukai', questionIndex: 1, groupIndex: 0 },
  ],
});

/**
 * Nhật ký giả: unique `(user, event_key)`, XP theo chính sách thật kể cả trần
 * theo đề, và XP lượt làm đóng dấu vào receipt — y như cổng ghi thật.
 */
const fakeJournal = () => {
  const events = new Map();
  const paid = new Map();
  return {
    events,
    async findEventByKey({ userId, eventKey }) {
      return events.get(`${userId}|${eventKey}`) ?? null;
    },
    async recordActivity(activity, options) {
      const key = `${activity.userId}|${activity.occurrenceKey}`;
      if (events.has(key)) return { xpAwarded: 0, xpRemaining: null, duplicate: true };
      const awardedBefore = paid.get(activity.sourceId) ?? 0;
      const { xp, remaining } = rewardFor(activity.type, activity.context?.outcome, { awardedBefore });
      paid.set(activity.sourceId, awardedBefore + xp);
      events.set(key, {
        ...activity,
        session: options.session,
        receipt: { ...activity.context?.receipt, xp: { awarded: xp, remaining } },
      });
      return { xpAwarded: xp, xpRemaining: remaining, duplicate: false };
    },
  };
};

const fakeRepository = ({ exam = EXAM_DOC } = {}) => {
  const state = { saved: [], sessions: [] };
  return {
    state,
    async findExam(id, { session } = {}) {
      state.sessions.push(session);
      return exam;
    },
    async saveHistory(doc, { session } = {}) {
      state.sessions.push(session);
      state.saved.push(doc);
      return { _id: 'h1', ...doc };
    },
  };
};

const buildService = (repository, { sectionScores = PASSING, journal = fakeJournal() } = {}) => {
  const service = createJlptSubmissionService({
    repository,
    submitter: createAttemptSubmitter({
      streak: journal,
      repository: journal,
      unitOfWork: { run: (fn) => fn({ session: 'sess' }) },
      clock: () => new Date('2026-09-19T03:00:00.000Z'),
    }),
    score: scorerFor(sectionScores),
    now: () => new Date('2026-09-19T03:00:00.000Z'),
  });
  service.journal = journal;
  return service;
};

const submit = (service, { answers = [{ question_key: 'q1', selected: 1 }], attemptId = ATTEMPT, timeSpent = 3600 } = {}) =>
  service.submit({ userId: USER, examId: EXAM, attemptId, answers, timeSpent });

test('nộp đề lần đầu trả kết quả đã chấm và ghi 20 XP', async () => {
  const repository = fakeRepository();
  const service = buildService(repository);

  const { result, replayed, xpAwarded } = await submit(service);

  assert.equal(replayed, false);
  assert.equal(result.total_score, 120);
  assert.equal(result.max_score, 180);
  assert.equal(result.pass_mark, 95);
  assert.equal(result.raw_score, 120);
  assert.equal(result.passed, true);
  assert.deepEqual(result.parts.map((part) => [part.key, part.score, part.min]), [
    ['language', 40, 19],
    ['reading', 40, 19],
    ['listening', 40, 19],
  ]);
  assert.equal(repository.state.saved[0].patch.score, 120);
  assert.equal(repository.state.saved[0].patch.max_score, 180);
  assert.equal(result.duration, 3600);
  assert.equal(xpAwarded, 20);
  assert.equal(repository.state.saved.length, 1);
});

test('điểm dưới mức đạt trả Trượt, XP vẫn là 20 vì đã nộp hợp lệ', async () => {
  const service = buildService(fakeRepository(), { sectionScores: { moji_goi: 10, bunpou: 10, dokkai: 20, choukai: 20 } });
  const { result, xpAwarded } = await submit(service);

  assert.equal(result.total_score, 60);
  assert.equal(result.passed, false);
  assert.equal(xpAwarded, 20);
});

test('đủ tổng điểm mà liệt phần Nghe vẫn là Trượt, và lịch sử ghi đúng như vậy', async () => {
  const repository = fakeRepository();
  const service = buildService(repository, { sectionScores: { moji_goi: 30, bunpou: 30, dokkai: 60, choukai: 10 } });
  const { result } = await submit(service);

  assert.equal(result.total_score, 130);
  assert.equal(result.passed, false);
  assert.equal(result.parts.find((part) => part.key === 'listening').reached_min, false);
  assert.equal(repository.state.saved[0].patch.is_passed, false);
});

test('gửi lại cùng attempt_id trả đúng kết quả lần đó, không ghi đè lịch sử', async () => {
  const repository = fakeRepository();
  const service = buildService(repository);

  const first = await submit(service);
  const retry = await submit(service);

  assert.equal(retry.replayed, true);
  assert.deepEqual(retry.result, first.result);
  assert.equal(retry.xpAwarded, 0);
  assert.equal(repository.state.saved.length, 1);
});

test('lần thi thứ hai điểm khác không làm hỏng kết quả retry của lần đầu', async () => {
  // `LearningHistory` chỉ giữ một bản ghi cho mỗi (user, đề), nên bản ghi đó
  // không định danh được một lần nộp. Receipt trong nhật ký mới là thứ giữ
  // đúng điểm của từng lượt (spec §3.3).
  const repository = fakeRepository();
  const service = buildService(repository);
  const first = await submit(service);

  service.scoreOverride = null;
  const second = await buildService(repository, {
    sectionScores: { moji_goi: 10, bunpou: 10, dokkai: 20, choukai: 20 },
    journal: service.journal,
  }).submit({ userId: USER, examId: EXAM, attemptId: OTHER_ATTEMPT, answers: [{ question_key: 'q1', selected: 2 }], timeSpent: 100 });
  assert.equal(second.result.total_score, 60);

  const replayFirst = await submit(service);
  assert.equal(replayFirst.result.total_score, first.result.total_score);
});

test('cùng attempt_id mà bài làm khác bị từ chối 409', async () => {
  const service = buildService(fakeRepository());
  await submit(service);

  await assert.rejects(
    submit(service, { answers: [{ question_key: 'q1', selected: 4 }] }),
    (error) => {
      assert.equal(error.status, 409);
      return true;
    },
  );
});

test('đề chưa xuất bản hoặc không tồn tại trả 404 và không ghi gì', async () => {
  const missing = buildService(fakeRepository({ exam: null }));
  await assert.rejects(submit(missing), (error) => {
    assert.equal(error.status, 404);
    return true;
  });
  assert.equal(missing.journal.events.size, 0);

  const unpublished = buildService(fakeRepository({ exam: { ...EXAM_DOC, is_published: false } }));
  await assert.rejects(submit(unpublished), (error) => {
    assert.equal(error.status, 404);
    return true;
  });
});

test('thiếu thời gian làm bài thì lấy trọn thời lượng đề', async () => {
  const service = buildService(fakeRepository());
  const { result } = await service.submit({
    userId: USER,
    examId: EXAM,
    attemptId: ATTEMPT,
    answers: [{ question_key: 'q1', selected: 1 }],
  });

  assert.equal(result.duration, 105 * 60);
});

test('thi lại cùng đề bằng lượt mới: có điểm mới nhưng không cộng thêm XP', async () => {
  const service = buildService(fakeRepository());

  const first = await submit(service);
  const again = await submit(service, { attemptId: OTHER_ATTEMPT });

  assert.deepEqual(first.result.xp, { awarded: 20, remaining: 0 });
  assert.equal(again.replayed, false);
  assert.deepEqual(again.result.xp, { awarded: 0, remaining: 0 });
});
