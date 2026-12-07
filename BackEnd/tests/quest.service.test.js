import assert from 'node:assert/strict';
import test from 'node:test';

import { ApiError } from '../src/shared/http/api-error.js';
import {
  ACTIVITY_QUESTS,
  pickActivityQuests,
  questsView,
  shiftDay,
  XP_QUEST_ID,
} from '../src/modules/quests/quest-rules.js';
import { createQuestRepository } from '../src/modules/quests/quest.repository.js';
import { createQuestService } from '../src/modules/quests/quest.service.js';
import * as policy from '../src/modules/streaks/streak-policy.js';

const NOW = new Date('2026-12-03T05:00:00.000Z'); // 12:00 giờ Việt Nam
const DAY = '2026-12-03';

test('người mới chưa có thói quen nào: hai nhiệm vụ ai cũng làm được', () => {
  assert.deepEqual(pickActivityQuests({ userId: 'u1', dayKey: DAY, recentTypes: [] }), ['lesson_items', 'exercise']);
});

test('ưu tiên loại hoạt động người học đã làm; thiếu thì lấp theo thứ tự dễ trước', () => {
  const picked = pickActivityQuests({ userId: 'u1', dayKey: DAY, recentTypes: ['srs.review', 'login'] });
  assert.deepEqual(picked, ['review', 'lesson_items']);
});

test('cùng người cùng ngày luôn ra cùng nhiệm vụ; các ngày khác nhau thì xoay vòng', () => {
  const recentTypes = ['srs.review', 'lesson.progress', 'exercise.submit', 'lesson.complete'];
  const first = pickActivityQuests({ userId: 'u1', dayKey: DAY, recentTypes });
  assert.deepEqual(pickActivityQuests({ userId: 'u1', dayKey: DAY, recentTypes }), first);
  assert.equal(first.length, 2);
  assert.notEqual(first[0], first[1]);

  const seen = new Set();
  for (let offset = 0; offset < 14; offset += 1) {
    for (const id of pickActivityQuests({ userId: 'u1', dayKey: shiftDay(DAY, offset), recentTypes })) seen.add(id);
  }
  assert.deepEqual([...seen].sort(), Object.keys(ACTIVITY_QUESTS).sort());
});

test('tiến độ dừng ở mốc; nhiệm vụ cuối luôn là mục tiêu XP người học đặt', () => {
  const quests = questsView({
    activityIds: ['review', 'exercise'],
    counts: { 'srs.review': 22 },
    studyXp: 12,
    dailyGoal: 30,
  });

  assert.deepEqual(quests, [
    { id: 'review', title: 'Ôn 15 thẻ', progress: 15, goal: 15, completed: true },
    { id: 'exercise', title: 'Làm 1 bài tập', progress: 0, goal: 1, completed: false },
    { id: XP_QUEST_ID, title: 'Đạt 30 XP hôm nay', progress: 12, goal: 30, completed: false },
  ]);
});

test('shiftDay lùi ngày qua ranh giới tháng và năm', () => {
  assert.equal(shiftDay('2026-01-03', -14), '2025-12-20');
  assert.equal(shiftDay('2026-03-01', -1), '2026-02-28');
});

/** Repository và các dịch vụ giả: ghi lại lời gọi để kiểm khoá ngày. */
const build = ({ events = [], recentTypes = [], claimed = false, goal = 20 } = {}) => {
  const calls = [];
  const repository = {
    async eventsOfDay(args) { calls.push(['eventsOfDay', args]); return events; },
    async typesBetween(args) { calls.push(['typesBetween', args]); return recentTypes; },
    async hasEvent(args) { calls.push(['hasEvent', args]); return claimed; },
  };
  const recorded = [];
  const streak = {
    async recordActivity(activity, options) {
      recorded.push([activity, options]);
      return { xpAwarded: policy.xpFor(activity.type), duplicate: false };
    },
  };
  const unitOfWork = { run: (fn) => fn({ session: 'S' }) };
  const service = createQuestService({
    repository,
    settings: { get: async () => ({ daily_goal_xp: goal }) },
    streak,
    unitOfWork,
    clock: () => NOW,
  });
  return { service, calls, recorded };
};

const allDoneEvents = [
  ...Array.from({ length: 5 }, () => ({ type: 'lesson.progress', xp_delta: 2 })),
  { type: 'exercise.submit', xp_delta: 10 },
  { type: 'achievement.unlock', xp_delta: 500 },
];

test('đọc nhiệm vụ hôm nay theo giờ Việt Nam; thưởng huy hiệu không tính vào XP học', async () => {
  const { service, calls } = build({ events: allDoneEvents });

  const view = await service.today({ userId: 'u1' });

  assert.equal(view.day, DAY);
  assert.equal(view.reward_xp, 20);
  assert.equal(view.claimed, false);
  assert.equal(view.all_completed, true);
  assert.deepEqual(view.quests.at(-1), { id: 'xp_goal', title: 'Đạt 20 XP hôm nay', progress: 20, goal: 20, completed: true });
  assert.deepEqual(calls, [
    ['eventsOfDay', { userId: 'u1', dayKey: DAY }],
    ['typesBetween', { userId: 'u1', fromDay: '2026-11-19', beforeDay: DAY }],
    ['hasEvent', { userId: 'u1', eventKey: `daily-quests:u1:${DAY}` }],
  ]);
});

test('XP của event lạ (dữ liệu cũ) bị bỏ qua thay vì làm hỏng phép cộng', async () => {
  const { service } = build({ events: [{ type: 'legacy.unknown', xp_delta: 99 }, { type: 'srs.review' }] });
  const view = await service.today({ userId: 'u1' });
  assert.equal(view.quests.at(-1).progress, 0);
});

test('nhận thưởng ghi một hoạt động thưởng, khoá theo người và ngày, trong transaction', async () => {
  const { service, recorded } = build({ events: allDoneEvents });

  const result = await service.claim({ userId: 'u1' });

  assert.equal(result.claimed, true);
  assert.equal(result.xp_awarded, 20);
  assert.deepEqual(recorded, [[
    { userId: 'u1', type: 'quest.daily', sourceId: DAY, occurrenceKey: `daily-quests:u1:${DAY}` },
    { session: 'S', now: NOW },
  ]]);
});

test('chưa xong đủ ba nhiệm vụ thì không nhận được thưởng', async () => {
  const { service, recorded } = build({ events: [{ type: 'lesson.progress', xp_delta: 2 }] });

  await assert.rejects(
    service.claim({ userId: 'u1' }),
    (error) => error instanceof ApiError && error.status === 409 && error.code === 'QUESTS_NOT_COMPLETED',
  );
  assert.deepEqual(recorded, []);
});

test('bấm nhận lần hai trả trạng thái đã nhận với 0 XP, không ghi thêm', async () => {
  const { service, recorded } = build({ events: allDoneEvents, claimed: true });

  const result = await service.claim({ userId: 'u1' });

  assert.equal(result.claimed, true);
  assert.equal(result.xp_awarded, 0);
  assert.deepEqual(recorded, []);
});

test('thưởng nhiệm vụ không phải hoạt động học và có XP cố định ở bảng chính sách', () => {
  assert.equal(policy.DAILY_QUEST_REWARD_TYPE, 'quest.daily');
  assert.equal(policy.countsAsStudy('quest.daily'), false);
  assert.equal(policy.xpFor('quest.daily'), 20);
});

test('repository lọc theo người học và khoảng ngày', async () => {
  const calls = [];
  const repository = createQuestRepository({
    ActivityEvent: {
      find: (filter) => {
        calls.push(['find', filter]);
        const query = { select: (fields) => { calls.push(['select', fields]); return query; }, lean: async () => [] };
        return query;
      },
      distinct: async (field, filter) => { calls.push(['distinct', field, filter]); return ['srs.review']; },
      exists: async (filter) => { calls.push(['exists', filter]); return null; },
    },
  });

  await repository.eventsOfDay({ userId: 'u1', dayKey: DAY });
  assert.deepEqual(await repository.typesBetween({ userId: 'u1', fromDay: '2026-11-19', beforeDay: DAY }), ['srs.review']);
  assert.equal(await repository.hasEvent({ userId: 'u1', eventKey: 'k' }), false);

  assert.deepEqual(calls, [
    ['find', { user: 'u1', day_key: DAY }],
    ['select', 'type xp_delta'],
    ['distinct', 'type', { user: 'u1', day_key: { $gte: '2026-11-19', $lt: DAY } }],
    ['exists', { user: 'u1', event_key: 'k' }],
  ]);
});
