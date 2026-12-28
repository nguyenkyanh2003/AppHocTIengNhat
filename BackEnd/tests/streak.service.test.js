import assert from 'node:assert/strict';
import test from 'node:test';

import { RetryTransaction } from '../src/shared/db/unit-of-work.js';
import { createStreakService } from '../src/modules/streaks/streak.service.js';
import { POLICY_VERSION } from '../src/modules/streaks/streak-policy.js';

const NOW = new Date('2026-09-11T03:00:00.000Z'); // 10:00 giờ Việt Nam.

/** Cổng huy hiệu không cấp gì — test nào cần huy hiệu tự truyền cổng riêng. */
const NO_ACHIEVEMENTS = Object.freeze({
  findUnlocked: async () => [],
  markCompleted: async () => assert.fail('không có huy hiệu nào để ghi'),
});

/** Không có mục tiêu học tập nào để xét — test streak không chạm MongoDB. */
const NO_GOALS = Object.freeze({ recordReached: async () => [] });
const TODAY = '2026-09-11';

/**
 * Repository giả mô phỏng đúng hai thứ mà cả thiết kế dựa vào: unique index
 * trên `(user, event_key)` và CAS trên `revision`.
 *
 * Mô phỏng chứ không chỉ ghi lại lời gọi — nếu chỉ ghi lại, test sẽ khẳng
 * định được "có gọi insertEvent" nhưng không khẳng định được điều thật sự
 * quan trọng: gửi lại cùng một khoá thì **không** có gì được cộng thêm.
 */
const fakeRepository = ({ summary = {}, failCasTimes = 0 } = {}) => {
  const state = {
    revision: 0,
    current_streak: 0,
    longest_streak: 0,
    last_activity_day: null,
    total_xp: 0,
    total_active_days: 0,
    freezes_available: 0,
    ...summary,
  };
  const eventKeys = new Set();
  const calls = [];
  let casFailuresLeft = failCasTimes;

  return {
    state,
    calls,
    events: [],
    days: [],
    async ensureSummary({ userId, session }) {
      calls.push(['ensureSummary', { userId, session }]);
      return { ...state };
    },
    async findByUser({ userId, session }) {
      calls.push(['findByUser', { userId, session }]);
      return { ...state };
    },
    async findEventByKey({ userId, eventKey, session }) {
      calls.push(['findEventByKey', { userId, eventKey, session }]);
      return this.events.find((event) => event.eventKey === eventKey) ?? null;
    },
    async sourceXp({ userId, type, sourceId, session }) {
      calls.push(['sourceXp', { userId, type, sourceId, session }]);
      return this.events
        .filter((event) => event.type === type && event.sourceId === sourceId)
        .reduce((total, event) => total + (event.xpDelta ?? 0), 0);
    },
    async insertEvent(args) {
      calls.push(['insertEvent', args]);
      if (eventKeys.has(args.eventKey)) {
        // Y như repository thật: xin chạy lại cả giao dịch, không trả `null`.
        throw new RetryTransaction();
      }
      eventKeys.add(args.eventKey);
      const saved = { _id: `e${eventKeys.size}`, ...args };
      this.events.push(saved);
      return saved;
    },
    async casSummary({ userId, expectedRevision, patch, inc, session }) {
      calls.push(['casSummary', { userId, expectedRevision, patch, inc, session }]);
      if (casFailuresLeft > 0) {
        casFailuresLeft -= 1;
        // Một request khác vừa ghi: revision tiến lên, CAS này thua.
        state.revision += 1;
        return null;
      }
      if (expectedRevision !== state.revision) return null;
      Object.assign(state, patch);
      for (const [field, amount] of Object.entries(inc ?? {})) {
        state[field] = (state[field] ?? 0) + amount;
      }
      state.revision += 1;
      return { ...state };
    },
    async upsertDay(args) {
      calls.push(['upsertDay', args]);
      this.days.push(args);
      return { matchedCount: 1 };
    },
  };
};

const namesOf = (repository) => repository.calls.map(([name]) => name);
const callsTo = (repository, name) =>
  repository.calls.filter(([called]) => called === name).map(([, args]) => args);

const activity = (over = {}) => ({
  userId: 'u1',
  type: 'lesson.complete',
  sourceId: 'l1',
  occurrenceKey: 'lesson-complete:l1',
  ...over,
});

// --- chữ ký và xác thực đầu vào -------------------------------------------

test('recordActivity takes the activity and its transaction context separately', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { session: 'sess', now: NOW });

  assert.equal(result.xpAwarded, 20);
  assert.equal(result.currentStreak, 1);
  assert.equal(result.isNewDay, true);
  assert.equal(result.duplicate, false);
});

test('mỗi lần ghi hoạt động học đều xét mục tiêu trong cùng transaction, kể cả lần trùng', async () => {
  // Lần trùng vẫn phải xét: bỏ "Đã nhớ" rồi bấm lại là hoạt động trùng (không
  // thêm XP) nhưng có thể làm số đã học chạm mốc của mục tiêu.
  const calls = [];
  const goals = { recordReached: async (args) => { calls.push(args); return []; } };
  const service = createStreakService({ goals, achievements: NO_ACHIEVEMENTS, repository: fakeRepository() });

  await service.recordActivity(activity(), { session: 'sess', now: NOW });
  const again = await service.recordActivity(activity(), { session: 'sess', now: NOW });

  assert.equal(again.duplicate, true);
  assert.deepEqual(calls, [
    { userId: activity().userId, at: NOW, session: 'sess' },
    { userId: activity().userId, at: NOW, session: 'sess' },
  ]);
});

test('an activity without an occurrence key is refused, not given an invented one', async () => {
  // Bịa khoá từ `type:sourceId` là đúng cái làm cho `srs.review` không thể
  // chống trùng: một thẻ được ôn lại nhiều lần, nên ID thẻ không định danh
  // được lượt ôn. Caller là service nghiệp vụ — nó biết khoá thật.
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository: fakeRepository() });
  await assert.rejects(
    service.recordActivity(activity({ occurrenceKey: undefined }), { now: NOW }),
    (error) => error.status === 400 && error.code === 'MISSING_OCCURRENCE_KEY',
  );
});

test('an unknown activity type is a 400 before anything is written', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await assert.rejects(
    service.recordActivity(activity({ type: 'lesson.finish' }), { now: NOW }),
    (error) => error.status === 400,
  );
  assert.equal(repository.events.length, 0);
  assert.equal(namesOf(repository).includes('casSummary'), false);
});

// --- chống trùng -----------------------------------------------------------

test('replaying the same occurrence key changes nothing at all', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const first = await service.recordActivity(activity(), { now: NOW });
  const before = { ...repository.state };
  repository.calls.length = 0;

  const second = await service.recordActivity(activity(), { now: NOW });

  assert.equal(first.xpAwarded, 20);
  assert.equal(second.xpAwarded, 0);
  assert.equal(second.duplicate, true);
  // Trạng thái phải đứng yên tuyệt đối — kể cả `revision`.
  assert.deepEqual(repository.state, before);
  assert.equal(namesOf(repository).includes('casSummary'), false);
  assert.equal(namesOf(repository).includes('upsertDay'), false);
});

test('a duplicate still reports the streak the user actually has', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  const second = await service.recordActivity(activity(), { now: NOW });
  assert.equal(second.currentStreak, 1);
});

test('two different activities on one day both earn XP but make one study day', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await service.recordActivity(activity(), { now: NOW });
  await service.recordActivity(
    activity({
      type: 'exercise.submit',
      sourceId: 'ex1',
      occurrenceKey: 'exercise:att-1',
      context: { outcome: { passed: true } },
    }),
    { now: NOW },
  );

  // 20 (hoàn thành bài) + 10 (bài tập đạt) — không bên nào đè mất bên nào.
  assert.equal(repository.state.total_xp, 30);
  assert.equal(repository.state.current_streak, 1);
  assert.equal(repository.state.total_active_days, 1);
  assert.equal(repository.days.length, 2);
  assert.ok(repository.days.every((day) => day.dayKey === TODAY));
});

test('the duplicate guard is the event key alone, never a list read from the summary', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });
  repository.calls.length = 0;
  await service.recordActivity(activity(), { now: NOW });

  // Lần hai không ghi gì: câu trả lời đến từ chính khoá event.
  assert.equal(namesOf(repository).includes('insertEvent'), false);
  assert.deepEqual(namesOf(repository).slice(0, 2), ['ensureSummary', 'findEventByKey']);
});

test('the first write locks the summary before reading anything, then looks up the key and inserts', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  // Khoá dòng tóm tắt trước mọi phép đọc: hai lượt nộp song song phải xếp hàng, nếu
  // không cả hai cùng thấy "chưa trả XP cho bài này" và trần XP theo nguồn bị vượt.
  const order = namesOf(repository);
  const insertIndex = order.indexOf('insertEvent');
  assert.ok(insertIndex >= 0);
  assert.deepEqual(order.slice(0, insertIndex), ['ensureSummary', 'findEventByKey']);
});

// --- thứ tự ghi ------------------------------------------------------------

test('the event is written before the summary is touched', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  const order = namesOf(repository);
  assert.ok(order.indexOf('insertEvent') < order.indexOf('casSummary'), order.join(' → '));
  assert.ok(order.indexOf('insertEvent') < order.indexOf('upsertDay'), order.join(' → '));
});

test('the event carries the day, the policy stamp and the graded XP', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(
    activity({
      type: 'exercise.submit',
      sourceId: 'ex1',
      occurrenceKey: 'exercise:att-1',
      context: { outcome: { passed: false } },
    }),
    { now: NOW },
  );

  const [event] = repository.events;
  assert.equal(event.eventKey, 'exercise:att-1');
  assert.equal(event.dayKey, TODAY);
  assert.equal(event.xpDelta, 5);
  assert.equal(event.countsAsStudy, true);
  assert.equal(event.policyVersion, POLICY_VERSION);
  assert.equal(event.occurredAt, NOW);
});

test('a receipt from the caller is stored on the event for retry reads', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(
    activity({
      type: 'jlpt.submit',
      sourceId: 'exam1',
      occurrenceKey: 'jlpt:att-9',
      context: { receipt: { score: 88 } },
    }),
    { now: NOW },
  );
  // XP của lượt làm nằm trong receipt: gửi lại trả đúng con số lần đầu.
  assert.deepEqual(repository.events[0].receipt, { score: 88, xp: { awarded: 20, remaining: 0 } });
});

// --- trần XP theo bài tập / đề thi (mục 18) ----------------------------------

const attemptOf = (type, sourceId, attempt, passed) =>
  activity({ type, sourceId, occurrenceKey: `${type}:${attempt}`, context: { outcome: { passed } } });

test('nộp đi nộp lại một bài tập không cày được XP: chỉ được tới 10, làm đạt thì bù phần thiếu', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  const submit = (attempt, passed) =>
    service.recordActivity(attemptOf('exercise.submit', 'ex1', attempt, passed), { session: 'sess', now: NOW });

  const results = [];
  for (const [attempt, passed] of [['a1', false], ['a2', false], ['a3', true], ['a4', true]]) {
    const { xpAwarded, xpRemaining } = await submit(attempt, passed);
    results.push([xpAwarded, xpRemaining]);
  }

  assert.deepEqual(results, [[5, 5], [0, 5], [5, 0], [0, 0]]);
  assert.equal(repository.state.total_xp, 10);
  // Số đã nhận đọc trong cùng transaction với lần ghi.
  assert.ok(callsTo(repository, 'sourceXp').every((args) => args.session === 'sess'));
});

test('mỗi đề JLPT cho 20 XP một lần, thi lại không cộng thêm', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const first = await service.recordActivity(attemptOf('jlpt.submit', 'exam1', 'a1', false), { now: NOW });
  const again = await service.recordActivity(attemptOf('jlpt.submit', 'exam1', 'a2', true), { now: NOW });

  assert.deepEqual([first.xpAwarded, again.xpAwarded], [20, 0]);
  assert.equal(repository.state.total_xp, 20);
});

test('trần tính riêng cho từng bài: bài mới vẫn được đủ XP', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await service.recordActivity(attemptOf('exercise.submit', 'ex1', 'a1', true), { now: NOW });
  const other = await service.recordActivity(attemptOf('exercise.submit', 'ex2', 'a2', true), { now: NOW });

  assert.equal(other.xpAwarded, 10);
  assert.equal(repository.state.total_xp, 20);
});

test('lượt làm lại không còn XP vẫn là một ngày học: chuỗi vẫn nối', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  const tomorrow = new Date(NOW.getTime() + 24 * 60 * 60 * 1000);

  await service.recordActivity(attemptOf('exercise.submit', 'ex1', 'a1', true), { now: NOW });
  const repeat = await service.recordActivity(attemptOf('exercise.submit', 'ex1', 'a2', true), { now: tomorrow });

  assert.equal(repeat.xpAwarded, 0);
  assert.equal(repeat.isNewDay, true);
  assert.equal(repeat.currentStreak, 2);
  assert.equal(repository.events.at(-1).countsAsStudy, true);
  assert.equal(repository.days.at(-1).incDirectXp, 0, 'không tính vào mục tiêu XP ngày');
});

test('bài tập hay đề thi thiếu nguồn bị từ chối trước khi ghi, không được hưởng XP không trần', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await assert.rejects(
    service.recordActivity(attemptOf('exercise.submit', undefined, 'a1', true), { now: NOW }),
    (error) => error.status === 400 && error.code === 'MISSING_SOURCE_ID',
  );
  assert.equal(namesOf(repository).includes('insertEvent'), false);
});

test('hoạt động không có trần không phải đọc XP theo nguồn', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.equal(result.xpRemaining, null);
  assert.equal(namesOf(repository).includes('sourceXp'), false);
});

test('every repository call carries the session it was handed', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { session: 'sess', now: NOW });

  for (const [name, args] of repository.calls) {
    assert.equal(args.session, 'sess', `${name} phải chạy trong cùng transaction`);
  }
});

// --- cạnh tranh CAS --------------------------------------------------------

test('losing the revision race retries instead of dropping the event', async () => {
  // Event đã nằm trong DB rồi; bỏ cuộc ở đây nghĩa là XP của nó biến mất
  // vĩnh viễn và lần gửi lại sau sẽ bị chặn bởi chính khoá đó.
  const repository = fakeRepository({ failCasTimes: 2 });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.equal(result.xpAwarded, 20);
  assert.equal(repository.state.total_xp, 20);
  assert.equal(callsTo(repository, 'casSummary').length, 3);
  assert.equal(repository.events.length, 1, 'không được ghi event lần hai khi thử lại');
});

test('each CAS attempt re-reads the revision instead of reusing a stale one', async () => {
  const repository = fakeRepository({ failCasTimes: 1 });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  const attempts = callsTo(repository, 'casSummary');
  assert.notEqual(attempts[0].expectedRevision, attempts[1].expectedRevision);
});

test('a summary that never stops moving fails loudly instead of looping forever', async () => {
  const repository = fakeRepository({ failCasTimes: Number.MAX_SAFE_INTEGER });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await assert.rejects(
    service.recordActivity(activity(), { now: NOW }),
    (error) => error.status === 409 && error.code === 'STREAK_WRITE_CONFLICT',
  );
});

// --- ngày và chuỗi ---------------------------------------------------------

test('a consecutive day extends the streak and counts one more active day', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 5, longest_streak: 9, last_activity_day: '2026-09-10', total_active_days: 5 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.equal(result.currentStreak, 6);
  assert.equal(repository.state.longest_streak, 9);
  assert.equal(repository.state.total_active_days, 6);
});

test('a second activity on the same day does not count the day twice', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });
  await service.recordActivity(
    activity({ type: 'srs.review', sourceId: 'c1', occurrenceKey: 'srs:c1:2026-09-11' }),
    { now: NOW },
  );
  assert.equal(repository.state.total_active_days, 1);
});

test('the first activity ever starts the tracking window', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });
  assert.equal(repository.state.tracking_started_day, TODAY);
});

test('an existing tracking start is never moved forward', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 5, last_activity_day: '2026-09-10', tracking_started_day: '2026-01-01' },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });
  assert.equal(repository.state.tracking_started_day, '2026-01-01');
});

test('the day record gets the counters that belong to the activity', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(
    activity({
      type: 'srs.review',
      sourceId: 'c1',
      occurrenceKey: 'srs:c1:2026-09-11',
      context: { outcome: { remembered: true } },
    }),
    { now: NOW },
  );

  const [day] = repository.days;
  assert.equal(day.status, 'studied');
  assert.equal(day.dayKey, TODAY);
  assert.equal(day.incDirectXp, 2);
  assert.equal(day.incReviewCount, 1);
  assert.equal(day.incCorrect, 1);
  assert.equal(day.incWrong, 0);
});

test('a wrong self report is counted as wrong but still earns the review XP', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(
    activity({
      type: 'srs.review',
      sourceId: 'c1',
      occurrenceKey: 'srs:c1:2026-09-11',
      context: { outcome: { remembered: false } },
    }),
    { now: NOW },
  );
  const [day] = repository.days;
  assert.equal(day.incCorrect, 0);
  assert.equal(day.incWrong, 1);
  assert.equal(day.incDirectXp, 2);
});

// --- hoạt động 0 XP --------------------------------------------------------

test('logging in is recorded but is not a study day and earns nothing', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(
    activity({ type: 'login', sourceId: 'u1', occurrenceKey: 'login:u1:2026-09-11' }),
    { now: NOW },
  );

  assert.equal(result.xpAwarded, 0);
  assert.equal(result.currentStreak, 0, 'đăng nhập không được mở chuỗi');
  assert.equal(repository.state.total_xp, 0);
  assert.equal(repository.state.current_streak, 0);
  assert.equal(repository.state.last_activity_day, null);
  assert.equal(repository.days.length, 0, 'không ghi ngày học cho lần đăng nhập');
});

test('a non-study activity is still journalled so it cannot be replayed', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(
    activity({ type: 'login', sourceId: 'u1', occurrenceKey: 'login:u1:2026-09-11' }),
    { now: NOW },
  );
  assert.equal(repository.events.length, 1);
  assert.equal(repository.events[0].countsAsStudy, false);
});

// --- mốc huy hiệu ----------------------------------------------------------

test('crossing a milestone emits exactly one reward event that is not study', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10' },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.deepEqual(result.milestonesReached, [7]);
  const reward = repository.events.find((event) => event.type === 'streak.milestone');
  assert.ok(reward, 'phải có event thưởng');
  assert.equal(reward.countsAsStudy, false);
  assert.equal(reward.eventKey, 'streak-milestone:u1:7');
  // Event thưởng không được làm phát sinh thêm ngày học hay thêm event học nào.
  assert.equal(repository.days.length, 1);
  assert.deepEqual(
    repository.events.map((event) => event.type).sort(),
    ['lesson.complete', 'streak.freeze_gift', 'streak.milestone'],
  );
});

test('a milestone is never awarded twice, even after the streak breaks and rebuilds', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10' },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  // Chuỗi đứt rồi leo lại đúng mốc 7 — khoá thưởng đã tồn tại nên không cấp lại.
  Object.assign(repository.state, { current_streak: 6, last_activity_day: '2026-09-11' });
  await service.recordActivity(activity({ occurrenceKey: 'lesson-complete:l2', sourceId: 'l2' }), {
    now: new Date('2026-09-12T03:00:00.000Z'),
  });

  const rewards = repository.events.filter((event) => event.type === 'streak.milestone');
  assert.equal(rewards.length, 1);
});

test('no milestone means no reward event', async () => {
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  const result = await service.recordActivity(activity(), { now: NOW });
  assert.deepEqual(result.milestonesReached, []);
  assert.equal(repository.events.length, 1);
});

// --- huy hiệu do server xác minh -------------------------------------------

/** Cổng huy hiệu giả: luôn báo đạt các huy hiệu cho sẵn, ghi lại mọi lần gọi. */
const unlockingAchievements = (unlocked) => ({
  lookups: [],
  completed: [],
  async findUnlocked(args) {
    this.lookups.push(args);
    return unlocked;
  },
  async markCompleted(args) {
    this.completed.push(args);
  },
});

/** Cổng thông báo giả: ghi lại thông báo huy hiệu đã gửi, không chạm MongoDB. */
const recordingNotifications = () => ({
  sent: [],
  async achievementUnlocked(args) {
    this.sent.push(args);
  },
});

const FIRST_STEP = Object.freeze({
  id: 'a1',
  xpReward: 100,
  progress: 7,
  name: 'Bước Đầu Tiên',
  description: 'Học 7 ngày liên tiếp',
  icon: '🔥',
  category: 'streak',
  rarity: 'rare',
});

test('an achievement the activity unlocks is awarded once, with its configured XP', async () => {
  const repository = fakeRepository();
  const achievements = unlockingAchievements([{ id: 'a1', xpReward: 100, progress: 5 }]);
  const notifications = recordingNotifications();
  const service = createStreakService({ goals: NO_GOALS, achievements, notifications, repository });

  const result = await service.recordActivity(activity(), { session: 'sess', now: NOW });

  assert.deepEqual(result.achievementsAwarded, [{ id: 'a1', xp: 100 }]);
  const reward = repository.events.find((event) => event.type === 'achievement.unlock');
  assert.equal(reward.eventKey, 'achievement:u1:a1');
  assert.equal(reward.xpDelta, 100);
  assert.equal(reward.countsAsStudy, false);
  // 20 XP của bài học + 100 XP huy hiệu, nhưng vẫn chỉ một ngày học.
  assert.equal(repository.state.total_xp, 120);
  assert.equal(repository.days.length, 1);
  assert.deepEqual(achievements.completed, [
    { userId: 'u1', achievementId: 'a1', progress: 5, earnedAt: NOW, session: 'sess' },
  ]);
});

test('achievements are judged on the snapshot before any reward XP', async () => {
  const repository = fakeRepository({ summary: { total_xp: 480 } });
  const achievements = unlockingAchievements([{ id: 'xp-500', xpReward: 100, progress: 500 }]);
  const notifications = recordingNotifications();
  const service = createStreakService({ goals: NO_GOALS, achievements, notifications, repository });

  await service.recordActivity(activity(), { session: 'sess', now: NOW });

  // XP của chính huy hiệu vừa cấp không nằm trong số đo đem đi xét.
  assert.deepEqual(achievements.lookups, [
    { userId: 'u1', snapshot: { currentStreak: 1, totalXp: 500 }, session: 'sess' },
  ]);
});

test('an achievement already recorded is not awarded again', async () => {
  const repository = fakeRepository();
  repository.events.push({ eventKey: 'achievement:u1:a1', type: 'achievement.unlock' });
  const achievements = unlockingAchievements([{ id: 'a1', xpReward: 100, progress: 5 }]);
  const notifications = recordingNotifications();
  const service = createStreakService({ goals: NO_GOALS, achievements, notifications, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.deepEqual(result.achievementsAwarded, []);
  assert.equal(repository.state.total_xp, 20);
  assert.deepEqual(achievements.completed, []);
  assert.deepEqual(notifications.sent, [], 'huy hiệu đã có thì không báo lại');
});

test('a newly awarded badge is announced to the learner in the same transaction', async () => {
  const repository = fakeRepository();
  const notifications = recordingNotifications();
  const service = createStreakService({
    goals: NO_GOALS,
    achievements: unlockingAchievements([FIRST_STEP]),
    notifications,
    repository,
  });

  await service.recordActivity(activity(), { session: 'sess', now: NOW });

  assert.deepEqual(notifications.sent, [{
    userId: 'u1',
    achievement: {
      id: 'a1',
      name: 'Bước Đầu Tiên',
      description: 'Học 7 ngày liên tiếp',
      icon: '🔥',
      category: 'streak',
      rarity: 'rare',
    },
    xp: 100,
    session: 'sess',
  }]);
});

test('a badge notification that cannot be written fails the whole award, not silently', async () => {
  // Nuốt lỗi ở đây sẽ để lại huy hiệu đã cấp mà người học không bao giờ được báo,
  // và khoá cấp một lần làm nó không bao giờ được báo lại.
  const failure = new Error('ghi thông báo hỏng');
  const service = createStreakService({
    goals: NO_GOALS,
    achievements: unlockingAchievements([FIRST_STEP]),
    notifications: { achievementUnlocked: async () => { throw failure; } },
    repository: fakeRepository(),
  });

  await assert.rejects(() => service.recordActivity(activity(), { session: 'sess', now: NOW }), failure);
});

test('earned achievements can be awarded outside a study activity, on the live streak', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 13, last_activity_day: '2026-09-10', total_xp: 300 },
  });
  const achievements = unlockingAchievements([{ ...FIRST_STEP, id: 'streak-7' }]);
  const notifications = recordingNotifications();
  const service = createStreakService({ goals: NO_GOALS, achievements, notifications, repository });

  const awarded = await service.awardEarnedAchievements('u1', { session: 'sess', now: NOW });

  assert.deepEqual(awarded, [{ id: 'streak-7', xp: 100 }]);
  assert.deepEqual(notifications.sent.map((sent) => [sent.achievement.id, sent.session]), [['streak-7', 'sess']]);
  assert.deepEqual(achievements.lookups[0].snapshot, { currentStreak: 13, totalXp: 300 });
  assert.equal(repository.state.total_xp, 400);
  // Không phải hoạt động học: không có ngày học nào được ghi.
  assert.equal(repository.days.length, 0);
});

test('a lapsed streak counts as zero when awarding outside a study activity', async () => {
  const repository = fakeRepository({ summary: { current_streak: 13, last_activity_day: '2026-09-01' } });
  const achievements = unlockingAchievements([]);
  await createStreakService({ goals: NO_GOALS, achievements, repository }).awardEarnedAchievements('u1', { now: NOW });

  assert.equal(achievements.lookups[0].snapshot.currentStreak, 0);
});

test('actions that are not study never trigger an achievement check', async () => {
  const achievements = unlockingAchievements([{ id: 'a1', xpReward: 100, progress: 5 }]);
  const notifications = recordingNotifications();
  const service = createStreakService({ goals: NO_GOALS, achievements, notifications, repository: fakeRepository() });

  await service.recordActivity(activity({ type: 'login', occurrenceKey: 'login:1' }), { now: NOW });

  assert.deepEqual(achievements.lookups, []);
  assert.deepEqual(notifications.sent, []);
});

// --- đường đọc -------------------------------------------------------------

test('reading the summary never writes, never spends, never rewards', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 5, last_activity_day: '2026-09-05', total_xp: 40 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const view = await service.readSummary({ userId: 'u1', now: NOW });

  assert.equal(view.current_streak, 0, 'nghỉ quá lâu thì hiển thị chuỗi đã đứt');
  assert.equal(view.total_xp, 40);
  assert.deepEqual(namesOf(repository), ['findByUser']);
});

test('a user who has never studied reads as all zeroes, not as an error', async () => {
  const repository = fakeRepository();
  repository.findByUser = async () => null;
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const view = await service.readSummary({ userId: 'u1', now: NOW });
  assert.equal(view.current_streak, 0);
  assert.equal(view.total_xp, 0);
});

test('a freeze that protects a gap is actually spent, not reused forever', async () => {
  // Ghi ngày `frozen` vào lịch mà không trừ kho băng nghĩa là băng vô hạn —
  // chuỗi không bao giờ đứt được nữa.
  const repository = fakeRepository({
    summary: {
      current_streak: 5,
      longest_streak: 5,
      last_activity_day: '2026-09-09',
      freezes_available: 2,
    },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await service.recordActivity(activity(), { now: NOW });

  assert.equal(repository.state.current_streak, 6);
  assert.equal(repository.state.freezes_available, 1);
  const frozen = repository.days.filter((day) => day.status === 'frozen');
  assert.deepEqual(frozen.map((day) => day.dayKey), ['2026-09-10']);
});

test('an activity already in the journal is answered from a read, without touching the write path', async () => {
  // Gửi lại lần hai phải đi nhánh trùng **trước** khi thử ghi: một lệnh ghi
  // đụng unique index sẽ huỷ cả transaction, kéo theo phần nghiệp vụ mà
  // caller vừa ghi trong cùng session đó.
  const repository = fakeRepository();
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  const activity = {
    userId: 'u1',
    type: 'lesson.progress',
    sourceId: 'l1',
    occurrenceKey: 'lesson-item:l1:vocabulary:v1',
  };

  const first = await service.recordActivity(activity, { session: 'sess', now: NOW });
  const again = await service.recordActivity(activity, { session: 'sess', now: NOW });

  assert.equal(first.xpAwarded, 2);
  assert.equal(again.xpAwarded, 0);
  assert.equal(again.duplicate, true);

  const inserts = repository.calls.filter(([name]) => name === 'insertEvent');
  assert.equal(inserts.length, 1, 'lần hai không được thử ghi event nữa');
  const lookups = repository.calls.filter(([name]) => name === 'findEventByKey');
  assert.equal(lookups.length, 2, 'mỗi lần ghi đều tra khoá trước');
  assert.equal(lookups[0][1].session, 'sess', 'tra khoá phải nằm trong cùng session');
});

test('losing the race to insert is raised so the whole transaction runs again', async () => {
  const repository = fakeRepository();
  // Khoá chưa có lúc tra, nhưng người khác chèn xong ngay trước lệnh ghi.
  repository.findEventByKey = async () => null;
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  const activity = { userId: 'u1', type: 'srs.review', sourceId: 'c1', occurrenceKey: 'k1' };

  await service.recordActivity(activity, { session: 'sess', now: NOW });

  await assert.rejects(
    service.recordActivity(activity, { session: 'sess', now: NOW }),
    RetryTransaction,
  );
});

// --- Phần B: quà băng ở mốc chuỗi ------------------------------------------------

const giftsOf = (repository) => repository.events.filter((event) => event.type === 'streak.freeze_gift');

test('crossing a milestone gifts one freeze under its own key', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10', freezes_available: 0 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { session: 'sess', now: NOW });

  assert.deepEqual(result.freezesGifted, [7]);
  assert.equal(repository.state.freezes_available, 1);
  const [gift] = giftsOf(repository);
  // Khoá quà băng tách khỏi khoá mốc chuỗi và huy hiệu (spec §5.2).
  assert.equal(gift.eventKey, 'streak-freeze:u1:7');
  assert.equal(gift.xpDelta, 0);
  assert.equal(gift.countsAsStudy, false);
  assert.deepEqual(gift.receipt, { granted: true });
  assert.equal(gift.session, 'sess');
  assert.equal(gift.policyVersion, POLICY_VERSION);
});

test('a full inventory keeps two freezes and the gift is not banked for later', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10', freezes_available: 2 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.deepEqual(result.freezesGifted, []);
  assert.equal(repository.state.freezes_available, 2);
  // Event vẫn được ghi để mốc này không bao giờ được tặng lại.
  const [gift] = giftsOf(repository);
  assert.deepEqual(gift.receipt, { granted: false });
});

test('a milestone gift is never given twice, even after the streak breaks and climbs again', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10', freezes_available: 0 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });
  await service.recordActivity(activity(), { now: NOW });

  Object.assign(repository.state, { current_streak: 6, last_activity_day: '2026-09-11', freezes_available: 0 });
  const again = await service.recordActivity(activity({ occurrenceKey: 'lesson-complete:l2', sourceId: 'l2' }), {
    now: new Date('2026-09-12T03:00:00.000Z'),
  });

  assert.deepEqual(again.freezesGifted, []);
  assert.equal(giftsOf(repository).length, 1);
  assert.equal(repository.state.freezes_available, 0);
});

test('the gap is settled with the old inventory before today\'s gift arrives', async () => {
  // Spec §5.2: tặng sau khi xử lý ngày và khoảng nghỉ — băng vừa kiếm hôm nay
  // không được dùng cứu khoảng nghỉ đã qua. Nghỉ 10/9, còn 1 băng: băng đó che
  // ngày 10, chuỗi lên 7, rồi mới nhận quà.
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-09', freezes_available: 1 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.equal(result.currentStreak, 7);
  assert.deepEqual(result.freezesGifted, [7]);
  assert.equal(repository.state.freezes_available, 1);
  const casPatches = callsTo(repository, 'casSummary').map(({ patch }) => patch?.freezes_available);
  // CAS thứ nhất trừ băng cho khoảng nghỉ, CAS sau mới cộng quà.
  assert.deepEqual(casPatches.filter((value) => value !== undefined), [0, 1]);
});

test('a gap that the old inventory cannot cover earns no gift', async () => {
  // Nghỉ hai ngày, chỉ còn 1 băng: băng vẫn bị tiêu cho ngày đầu nhưng chuỗi
  // đứt về 1, không vượt mốc nào nên không có quà.
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-08', freezes_available: 1 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  const result = await service.recordActivity(activity(), { now: NOW });

  assert.equal(result.currentStreak, 1);
  assert.deepEqual(result.freezesGifted, []);
  assert.equal(repository.state.freezes_available, 0);
  assert.deepEqual(
    repository.days.filter((day) => day.status === 'frozen').map((day) => day.dayKey),
    ['2026-09-09'],
  );
});

test('replaying the same activity gifts nothing more', async () => {
  const repository = fakeRepository({
    summary: { current_streak: 6, longest_streak: 6, last_activity_day: '2026-09-10', freezes_available: 0 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await service.recordActivity(activity(), { now: NOW });
  const replay = await service.recordActivity(activity(), { now: NOW });

  assert.equal(replay.duplicate, true);
  assert.deepEqual(replay.freezesGifted, []);
  assert.equal(giftsOf(repository).length, 1);
  assert.equal(repository.state.freezes_available, 1);
});

test('awarding earned achievements outside an activity never gifts freezes', async () => {
  // Đường này dùng cho lịch sử vừa nhập/seed: không phải "vừa vượt mốc bằng
  // hoạt động mới", nên không được phát bù băng (spec §5.2, không hồi tố).
  const repository = fakeRepository({
    summary: { current_streak: 30, longest_streak: 30, last_activity_day: '2026-09-11', freezes_available: 0 },
  });
  const service = createStreakService({ goals: NO_GOALS, achievements: NO_ACHIEVEMENTS, repository });

  await service.awardEarnedAchievements('u1', { now: NOW });

  assert.equal(giftsOf(repository).length, 0);
  assert.equal(repository.state.freezes_available, 0);
});
