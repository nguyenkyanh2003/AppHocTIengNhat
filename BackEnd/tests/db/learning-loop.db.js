import assert from 'node:assert/strict';
import test from 'node:test';

import { createSrsService, srsService } from '../../src/modules/srs/srs.service.js';
import { FREEZE_GIFT_TYPE } from '../../src/modules/streaks/streak-policy.js';
import { createStreakReadService, streakReadService } from '../../src/modules/streaks/streak-read.service.js';
import { addDays, dayKey } from '../../src/modules/streaks/streak-rules.js';
import { createStreakSettingsService } from '../../src/modules/streaks/streak-settings.service.js';
import { streakService } from '../../src/modules/streaks/streak.service.js';
import { vocabularyService } from '../../src/modules/vocabulary/vocabulary.service.js';
import * as tables from '../../src/shared/db/tables.js';
import { unitOfWork } from '../../src/shared/db/unit-of-work.js';
import { insert, makeUser, makeWord, useDatabase } from './support.js';

/**
 * Vòng học đi qua service thật và MySQL thật: ôn thẻ → XP → chuỗi ngày → huy hiệu → băng.
 * Test đơn vị dùng repository giả nên không thấy được giao dịch và khoá có thật sự giữ hay không.
 */
const db = useDatabase();

const TYPE = 'Vocabulary';
const HOUR = 60 * 60 * 1000;

const rowsOf = async (table, where) =>
  (await db()(table.name).where(table.matching(where)).orderBy('id')).map(table.fromRow);
const summaryOf = async (userId) => (await rowsOf(tables.userStreaks, { user: userId }))[0];
const cardOf = async (userId, wordId) => (await rowsOf(tables.srsCards, { user: userId, vocabulary: wordId }))[0];

/** Đánh dấu đã học rồi lùi hạn ôn về một giờ trước; trả hạn đúng như app sẽ đọc thấy. */
const makeDue = async (userId, wordId) => {
  await vocabularyService.markLearned({ id: wordId, userId });
  const due = new Date(Date.now() - HOUR);
  await db()('srs_cards').where({ user_id: userId, vocabulary_id: wordId }).update({ next_review: due });
  return due;
};

const review = (userId, itemId, expectedNextReview, service = srsService) =>
  service.review({ userId, itemId, itemType: TYPE, isCorrect: true, expectedNextReview });

const makeBadge = (over = {}) => insert(tables.achievements, {
  name: 'Từ đầu tiên', name_vi: 'Từ đầu tiên', description: 'x', description_vi: 'x', icon: '🌱',
  category: 'vocabulary', requirement_type: 'count', requirement_value: 1, xp_reward: 10, ...over,
});

// ---------------------------------------------------------------- ôn thẻ

test('hai thiết bị cùng chấm một thẻ: một bên thắng, một bên 409, XP và huy hiệu chỉ cộng một lần', async () => {
  const { _id: userId } = await makeUser();
  const word = await makeWord();
  await makeBadge();
  await Promise.all([1, 2].map(() => vocabularyService.markLearned({ id: word._id, userId })));
  assert.equal((await rowsOf(tables.srsCards, { user: userId })).length, 1, 'đánh dấu đồng thời chỉ tạo một thẻ');

  const due = await makeDue(userId, word._id);
  const outcomes = await Promise.allSettled([1, 2].map(() => review(userId, word._id, due)));
  const won = outcomes.filter(({ status }) => status === 'fulfilled');
  const lost = outcomes.filter(({ status }) => status === 'rejected');
  assert.equal(won.length, 1);
  assert.equal(won[0].value.box, 2);
  assert.equal(lost[0].reason.status, 409);

  assert.equal((await rowsOf(tables.activityEvents, { user: userId, type: 'srs.review' })).length, 1);
  assert.equal((await rowsOf(tables.userAchievements, { user: userId, is_completed: true })).length, 1);
  const summary = await summaryOf(userId);
  assert.equal(summary.total_xp, 12, '2 XP ôn thẻ + 10 XP huy hiệu');
  assert.equal(summary.current_streak, 1);
  assert.equal(summary.last_activity_day, dayKey(new Date()));

  await assert.rejects(review(userId, word._id, due), { code: 'SRS_NOT_DUE' });
  assert.equal((await summaryOf(userId)).total_xp, 12, 'gửi lại lượt cũ không cộng thêm');
});

test('thẻ khác trong cùng ngày thêm XP nhưng không thêm ngày; lịch sử phân trang đọc đủ', async () => {
  const { _id: userId } = await makeUser();
  for (const word of [await makeWord(), await makeWord(), await makeWord()]) {
    await review(userId, word._id, await makeDue(userId, word._id));
  }
  const summary = await summaryOf(userId);
  assert.deepEqual([summary.total_xp, summary.total_active_days], [6, 1]);

  const seen = [];
  let cursor;
  do {
    const page = await streakReadService.xpHistoryPage(userId, { limit: 1, cursor });
    seen.push(...page.data);
    cursor = page.next_cursor;
  } while (cursor);
  assert.equal(seen.length, 3);
  const days = await streakReadService.days(userId, { limit: 100 });
  assert.deepEqual(days.data.map((day) => day.review_count), [3]);
});

test('ghi hoạt động hỏng thì lịch ôn cũng quay lại như cũ', async () => {
  const { _id: userId } = await makeUser();
  const word = await makeWord();
  const due = await makeDue(userId, word._id);
  const failing = createSrsService({ streak: { recordActivity: async () => { throw new Error('ghi hoạt động hỏng'); } } });

  await assert.rejects(review(userId, word._id, due, failing), /ghi hoạt động hỏng/);
  const card = await cardOf(userId, word._id);
  assert.equal(card.box, 1);
  assert.equal(card.next_review.getTime(), due.getTime());
});

test('đặt lại lịch một lần; đặt lại bằng lịch cũ bị từ chối; xoá hai lần thì lần sau là false', async () => {
  const { _id: userId } = await makeUser();
  const word = await makeWord();
  await review(userId, word._id, await makeDue(userId, word._id));
  const target = { userId, itemId: word._id, itemType: TYPE };
  const { next_review: expectedNextReview } = await cardOf(userId, word._id);

  assert.equal((await srsService.reset({ ...target, expectedNextReview })).box, 1);
  await assert.rejects(srsService.reset({ ...target, expectedNextReview }), { code: 'SRS_PROGRESS_CHANGED' });
  assert.equal((await srsService.remove(target)).deleted, true);
  assert.equal((await srsService.remove(target)).deleted, false);
});

// ------------------------------------------------------- chuỗi ngày và băng

/** 12:00 giờ Việt Nam của ngày `key`. */
const noonOf = (key) => new Date(`${key}T12:00:00+07:00`);

/** Học một bài vào ngày `key`, trong giao dịch thật như app làm. */
const studyOn = (userId, key) =>
  unitOfWork.run(({ session }) => streakService.recordActivity(
    { userId, type: 'lesson.complete', sourceId: key, occurrenceKey: `lesson:${key}` },
    { session, now: noonOf(key) },
  ));

const readAt = (userId, key) => createStreakReadService({ clock: () => noonOf(key) }).summary(userId);

test('mốc 7 ngày tặng một băng, băng che ngày nghỉ, mốc 14 tặng băng thứ hai', async () => {
  const { _id: userId } = await makeUser();
  const today = dayKey(new Date());
  // Ngày 0–6 học, ngày 7 nghỉ, ngày 8–14 học; ngày 14 là hôm qua.
  const day = (index) => addDays(today, index - 15);
  const frozenDays = async () => (await rowsOf(tables.streakDays, { user: userId, status: 'frozen' })).map((row) => row.day_key);
  const gifts = () => rowsOf(tables.activityEvents, { user: userId, type: FREEZE_GIFT_TYPE });

  let last;
  for (let index = 0; index <= 6; index += 1) last = await studyOn(userId, day(index));
  assert.deepEqual(last.freezesGifted, [7]);
  let summary = await summaryOf(userId);
  assert.deepEqual([summary.current_streak, summary.freezes_available], [7, 1]);
  assert.equal((await gifts())[0].receipt.granted, true);

  assert.equal((await studyOn(userId, day(6))).duplicate, true);
  assert.equal((await gifts()).length, 1, 'gửi lại lượt cũ không tặng thêm');

  const projected = await readAt(userId, day(8));
  assert.deepEqual(projected.pending_frozen_days, [day(7)]);
  assert.deepEqual([projected.current_streak, projected.pending_freezes, projected.freezes_after_pending], [7, 1, 0]);
  assert.deepEqual(await frozenDays(), [], 'đọc không ghi gì');

  await studyOn(userId, day(8));
  assert.deepEqual(await frozenDays(), [day(7)]);
  summary = await summaryOf(userId);
  assert.deepEqual([summary.current_streak, summary.freezes_available], [8, 0], 'ngày băng che giữ chuỗi nhưng không cộng');

  for (let index = 9; index <= 14; index += 1) await studyOn(userId, day(index));
  summary = await summaryOf(userId);
  assert.deepEqual([summary.current_streak, summary.freezes_available], [14, 1]);
  assert.deepEqual((await gifts()).map((event) => event.source_id).sort(), ['14', '7']);

  const live = await readAt(userId, today);
  assert.deepEqual([live.current_streak, live.studied_today, live.pending_frozen_days.length], [14, false, 0]);
  assert.deepEqual([live.daily_goal.target_xp, live.daily_goal.today_xp, live.daily_goal.reached], [20, 0, false]);

  await studyOn(userId, today);
  const done = await readAt(userId, today);
  assert.deepEqual([done.current_streak, done.daily_goal.today_xp, done.daily_goal.reached], [15, 20, true]);
});

test('cài đặt mục tiêu: hai lần lưu đầu tiên cùng lúc không mất trường nào; mục tiêu mới có từ mai', async () => {
  const { _id: userId } = await makeUser();
  const today = dayKey(new Date());
  const tomorrow = addDays(today, 1);
  const on = (key) => createStreakSettingsService({ clock: () => noonOf(key) });

  assert.equal((await on(today).get(userId)).daily_goal_xp, 20);
  assert.equal((await rowsOf(tables.streakSettings, { user: userId })).length, 0, 'đọc không tạo cài đặt');

  await Promise.all([on(today).update(userId, { reminder_enabled: true }), on(today).update(userId, { reminder_time: '21:30' })]);
  const [stored, ...others] = await rowsOf(tables.streakSettings, { user: userId });
  assert.equal(others.length, 0);
  assert.deepEqual([stored.reminder_enabled, stored.reminder_time, stored.revision], [true, '21:30', 2]);

  const changed = await on(today).update(userId, { daily_goal_xp: 50 });
  assert.deepEqual([changed.daily_goal_xp, changed.next_daily_goal_xp, changed.next_goal_from], [20, 50, tomorrow]);
  assert.equal((await readAt(userId, today)).daily_goal.target_xp, 20);
  assert.equal((await on(tomorrow).get(userId)).daily_goal_xp, 50);

  assert.equal((await on(today).update(userId, { daily_goal_xp: 20 })).next_daily_goal_xp, null);
  await assert.rejects(on(today).update(userId, { reminder_time: '23:00' }), { code: 'INVALID_STREAK_SETTINGS' });
});
