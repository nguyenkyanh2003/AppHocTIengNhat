import assert from 'node:assert/strict';
import test from 'node:test';

import { achievementRepository as achievements } from '../../src/modules/achievements/achievement.repository.js';
import { goalRepository as goals } from '../../src/modules/goals/goal.repository.js';
import { lessonProgressRepository as progress } from '../../src/modules/lesson-progress/lesson-progress.repository.js';
import { questRepository as quests } from '../../src/modules/quests/quest.repository.js';
import { srsRepository as srs } from '../../src/modules/srs/srs.repository.js';
import { streakSettingsRepository } from '../../src/modules/streaks/streak-settings.repository.js';
import { streakRepository as streaks } from '../../src/modules/streaks/streak.repository.js';
import * as tables from '../../src/shared/db/tables.js';
import { unitOfWork } from '../../src/shared/db/unit-of-work.js';
import { insert, makeExercise, makeGrammar, makeKanji, makeLesson, makeUser, makeWord, useDatabase } from './support.js';

const db = useDatabase();
const at = (text) => new Date(text);
const plain = (rows) => rows.map((row) => ({ ...row }));
const NOW = at('2026-12-28T05:00:00Z');
const initial = { box: 1, streak: 0, next_review: NOW };

const card = (user, over) => insert(tables.srsCards, { user: user._id, item_type: 'Vocabulary', next_review: NOW, ...over });

// ---------------------------------------------------------------- lịch ôn

test('thẻ ôn trả item_id đúng loại; chỉ thấy thẻ của chính mình', async () => {
  const [user, other] = [await makeUser(), await makeUser()];
  const kanji = await makeKanji();
  const { progress: saved, created } = await srs.ensureProgress({ userId: user._id, itemId: kanji._id, itemType: 'Kanji', initial });
  assert.equal(created, true);
  assert.equal(saved.item_id, kanji._id);
  assert.equal('kanji' in saved, false);
  const key = { itemId: kanji._id, itemType: 'Kanji' };
  assert.equal(await srs.findProgress({ userId: other._id, ...key }), null);
  assert.equal(await srs.deleteProgress({ userId: other._id, ...key }), 0);
  assert.equal(await srs.deleteProgress({ userId: user._id, ...key }), 1);
});

test('hai request cùng đánh dấu một từ: một thẻ, đúng một bên được coi là tạo mới', async () => {
  const [user, word] = [await makeUser(), await makeWord()];
  const results = await Promise.all([1, 2, 3].map(() =>
    srs.ensureProgress({ userId: user._id, itemId: word._id, itemType: 'Vocabulary', initial })));
  assert.equal(results.filter((result) => result.created).length, 1);
  assert.equal(new Set(results.map((result) => result.progress._id)).size, 1);
});

test('thêm nhiều thẻ: đếm đúng thẻ mới, thẻ đã có giữ nguyên lịch', async () => {
  const [user, a, b] = [await makeUser(), await makeWord(), await makeWord()];
  await card(user, { vocabulary: a._id, box: 4, next_review: at('2027-01-01T00:00:00Z') });
  const input = { userId: user._id, itemIds: [a._id, b._id], itemType: 'Vocabulary', initial };
  assert.equal(await srs.ensureManyProgress(input), 1);
  assert.equal(await srs.ensureManyProgress({ ...input, itemIds: [] }), 0);
  const kept = await srs.findProgress({ userId: user._id, itemId: a._id, itemType: 'Vocabulary' });
  assert.equal(kept.box, 4);
  assert.equal(kept.next_review.toISOString(), '2027-01-01T00:00:00.000Z');
});

test('đợt ôn: quá hạn lâu nhất trước, loại thẻ đã bỏ qua trước khi cắt số lượng', async () => {
  const user = await makeUser();
  const [w1, w2, w3, k] = [await makeWord(), await makeWord(), await makeWord(), await makeKanji()];
  const first = await card(user, { vocabulary: w1._id, next_review: at('2026-12-20T00:00:00Z') });
  const second = await card(user, { vocabulary: w2._id, next_review: at('2026-12-21T00:00:00Z') });
  await card(user, { vocabulary: w3._id, next_review: at('2026-12-29T00:00:00Z') });
  const third = await card(user, { item_type: 'Kanji', kanji: k._id, next_review: at('2026-12-22T00:00:00Z') });

  const ids = async (query) => (await srs.findDueBatch({ userId: user._id, now: NOW, limit: 10, ...query })).map((item) => item._id);
  assert.deepEqual(await ids({}), [first._id, second._id, third._id]);
  assert.deepEqual(await ids({ excludeCardIds: [first._id], limit: 1 }), [second._id]);
  assert.deepEqual(await ids({ itemType: 'Kanji' }), [third._id]);
  assert.equal(await srs.countDue({ userId: user._id, now: NOW }), 3);
  assert.deepEqual(new Map((await srs.countDueByType({ userId: user._id, now: NOW })).map((row) => [row._id, row.count])), new Map([['Vocabulary', 2], ['Kanji', 1]]));
  assert.equal(await srs.countCards({ userId: user._id, itemType: 'Vocabulary' }), 3);
  assert.deepEqual(plain(await srs.countByBox({ userId: user._id })), [{ _id: 1, count: 4 }]);
});

test('dự báo ôn chia ngày theo giờ Việt Nam: 17:00 UTC đã là ngày hôm sau', async () => {
  const user = await makeUser();
  for (const time of ['2026-12-28T16:59:59.999Z', '2026-12-28T17:00:00Z', '2026-12-29T16:00:00Z']) {
    await card(user, { vocabulary: (await makeWord())._id, next_review: at(time) });
  }
  const rows = await srs.countDueByDay({ userId: user._id, until: at('2027-01-03T17:00:00Z') });
  assert.deepEqual(new Map(rows.map((row) => [row._id, row.count])), new Map([['2026-12-28', 1], ['2026-12-29', 2]]));
  assert.equal(await srs.countDueBetween({ userId: user._id, after: at('2026-12-28T16:59:59.999Z'), until: at('2026-12-28T17:00:00Z') }), 1);
});

test('hai thiết bị cùng chấm một thẻ: đúng một bên ghi được', async () => {
  const [user, word] = [await makeUser(), await makeWord()];
  const { progress: before } = await srs.ensureProgress({ userId: user._id, itemId: word._id, itemType: 'Vocabulary', initial });
  const answer = (box) => srs.compareAndSet({
    progress: before, expectedNextReview: before.next_review, dueBy: NOW, next: { box, streak: 1, next_review: at('2026-12-30T00:00:00Z') },
  });
  const results = await Promise.all([answer(2), answer(3)]);
  assert.equal(results.filter(Boolean).length, 1);
  assert.equal(results.find(Boolean).item_id, word._id);
});

test('chưa đến hạn hoặc thẻ đã bị xoá thì lệnh ghi lịch thua, không tạo lại thẻ', async () => {
  const [user, word] = [await makeUser(), await makeWord()];
  const key = { userId: user._id, itemId: word._id, itemType: 'Vocabulary' };
  const { progress: before } = await srs.ensureProgress({ ...key, initial: { ...initial, next_review: at('2027-01-01T00:00:00Z') } });
  const write = { progress: before, expectedNextReview: before.next_review, next: { box: 1, streak: 0, next_review: NOW } };
  assert.equal(await srs.compareAndSet({ ...write, dueBy: NOW }), null);
  assert.equal((await srs.compareAndSet(write)).next_review.toISOString(), NOW.toISOString());
  await srs.deleteProgress(key);
  assert.equal(await srs.compareAndSet(write), null);
  assert.equal(await srs.findProgress(key), null);
});

test('nội dung thẻ câu hỏi kèm cấp và tên bài; bài đang ẩn thì không trả ra', async () => {
  const shown = await makeExercise({ title: 'Bài mở', level: 'N4' });
  const hidden = await makeExercise({ is_active: false });
  const ids = [shown.questions[1]._id, hidden.questions[0]._id];
  const items = await srs.findContentByIds({ itemType: 'ExerciseQuestion', ids });
  assert.equal(items.length, 1);
  assert.deepEqual({ ...items[0], answers: items[0].answers.map((answer) => answer.content) }, {
    _id: ids[0], content: 'Câu 2', answers: ['đúng', 'sai'], level: 'N4', exercise_title: 'Bài mở',
  });
  assert.equal(await srs.contentExists({ itemType: 'ExerciseQuestion', itemId: ids[0] }), true);
  assert.equal(await srs.contentExists({ itemType: 'ExerciseQuestion', itemId: ids[1] }), false);
  assert.deepEqual(await srs.findContentByIds({ itemType: 'Vocabulary', ids: [] }), []);
  await assert.rejects(async () => srs.findContentByIds({ itemType: 'Grammar', ids }), RangeError);
});

test('hasCardsForItem nhìn mọi người dùng', async () => {
  const [user, word, free] = [await makeUser(), await makeWord(), await makeWord()];
  await card(user, { vocabulary: word._id });
  assert.equal(await srs.hasCardsForItem({ itemType: 'Vocabulary', itemId: word._id }), true);
  assert.equal(await srs.hasCardsForItem({ itemType: 'Vocabulary', itemId: free._id }), false);
  assert.deepEqual(await srs.findLearnedItemIds({ userId: user._id, itemType: 'Vocabulary' }), [word._id]);
});

// ---------------------------------------------------------- tiến độ bài học

const link = (kind, lesson, item, position = 0) => {
  const { table, column } = tables.LESSON_LINKS[kind];
  return db()(table).insert({ lesson_id: lesson._id, [column]: item._id, position });
};
const learn = (user, lesson, itemType, itemId, learned = true, totals = { vocabularies: 1, grammars: 0, kanjis: 1 }) =>
  unitOfWork.run(({ session }) => progress.applyItemLearned({
    userId: user._id, lessonId: lesson._id, totals, itemType, itemId, learned, at: NOW, session,
  }));

test('nội dung bài đọc từ bảng nối; chưa có dòng nối thì theo khoá ngoại; ngữ pháp đã ẩn không tính', async () => {
  const lesson = await makeLesson();
  const [linked, own] = [await makeWord(), await makeWord({ lesson: lesson._id })];
  await link('vocabulary', lesson, linked);
  const kanji = await makeKanji({ lessonId: lesson._id });
  const [shown, hidden] = [await makeGrammar(), await makeGrammar({ is_active: false })];
  await link('grammar', lesson, hidden, 0);
  await link('grammar', lesson, shown, 1);
  const content = await progress.findLessonContent(lesson._id);
  assert.deepEqual(content, { vocabularyIds: [linked._id], grammarIds: [shown._id], kanjiIds: [kanji._id] });
  assert.equal(content.vocabularyIds.includes(own._id), false);
  assert.equal(await progress.findLessonContent('f'.repeat(24)), null);
});

test('học đủ mục thì bài hoàn thành và chờ thưởng; học lại không đếm trùng; bỏ một mục thì dở dang lại', async () => {
  const [user, lesson, word, kanji] = [await makeUser(), await makeLesson(), await makeWord(), await makeKanji()];
  const first = await learn(user, lesson, 'vocabulary', word._id);
  assert.deepEqual([first.completed_vocabularies, first.is_completed, first.learned_vocabulary_ids], [1, false, [word._id]]);
  assert.equal((await learn(user, lesson, 'vocabulary', word._id)).completed_vocabularies, 1);

  const done = await learn(user, lesson, 'kanji', kanji._id);
  assert.equal(done.is_completed, true);
  assert.equal(done.completion_reward_state, 'pending');
  assert.equal(done.completed_at.toISOString(), NOW.toISOString());

  const undone = await learn(user, lesson, 'kanji', kanji._id, false);
  assert.deepEqual([undone.is_completed, undone.completed_kanjis, undone.completion_reward_state], [false, 0, 'pending']);
  assert.equal(undone.completed_at ?? null, null);
});

test('hai thiết bị cùng học hai mục cuối: không mất mục nào, bài hoàn thành', async () => {
  const [user, lesson, word, kanji] = [await makeUser(), await makeLesson(), await makeWord(), await makeKanji()];
  await Promise.all([learn(user, lesson, 'vocabulary', word._id), learn(user, lesson, 'kanji', kanji._id)]);
  const saved = await progress.findProgress({ userId: user._id, lessonId: lesson._id });
  assert.deepEqual([saved.completed_vocabularies, saved.completed_kanjis, saved.is_completed], [1, 1, true]);
});

test('mở bài hai lần chỉ tạo một dòng, lần sau cập nhật tổng; danh sách kèm bài, học gần nhất trước', async () => {
  const [user, a, b] = [await makeUser(), await makeLesson({ title: 'A', order: 3 }), await makeLesson({ title: 'B' })];
  const start = (lesson, total, time) => progress.startProgress({
    userId: user._id, lessonId: lesson._id, totals: { vocabularies: total, grammars: 0, kanjis: 0 }, at: at(time),
  });
  assert.equal((await start(a, 1, '2026-12-01T00:00:00Z')).created, true);
  await start(b, 1, '2026-12-02T00:00:00Z');
  const again = await start(a, 5, '2026-12-03T00:00:00Z');
  assert.deepEqual([again.created, again.progress.total_vocabularies], [false, 5]);
  const rows = await progress.findAllProgress(user._id);
  assert.deepEqual(rows.map((row) => row.lesson), [
    { _id: a._id, title: 'A', level: 'N5', order: 3 }, { _id: b._id, title: 'B', level: 'N5', order: 1 },
  ]);
  assert.equal(rows[0].completed_vocabularies, 0);
});

test('hoàn thành toàn bài ghi đủ mục từ nội dung thật; chưa mở bài thì null; reset xoá cả mục', async () => {
  const [user, lesson, w1, w2, kanji] = [await makeUser(), await makeLesson(), await makeWord(), await makeWord(), await makeKanji()];
  const complete = () => unitOfWork.run(({ session }) => progress.saveCompletion({
    userId: user._id, lessonId: lesson._id, content: { vocabularyIds: [w1._id, w2._id], grammarIds: [], kanjiIds: [kanji._id] },
    completedAt: NOW, lastStudiedAt: NOW, rewardState: 'pending', session,
  }));
  assert.equal(await complete(), null);
  await learn(user, lesson, 'vocabulary', w2._id);
  const saved = await complete();
  assert.deepEqual([saved.learned_vocabulary_ids, saved.total_vocabularies, saved.completed_kanjis, saved.is_completed], [[w1._id, w2._id], 2, 1, true]);
  await progress.markCompletionRewardGranted({ userId: user._id, lessonId: lesson._id });
  assert.equal((await progress.findProgress({ userId: user._id, lessonId: lesson._id })).completion_reward_state, 'granted');
  await progress.deleteProgress({ userId: user._id, lessonId: lesson._id });
  assert.equal((await db()('lesson_progress_items')).length, 0);
});

// ------------------------------------------------------------------ streak

const event = (user, key, over = {}) => ({
  userId: user._id, eventKey: key, type: 'srs.review', occurredAt: NOW, dayKey: '2026-12-28', xpDelta: 5, policyVersion: 'v1', ...over,
});

test('ghi trùng khoá hoạt động thì cả giao dịch chạy lại, lần sau thấy khoá đã có', async () => {
  const user = await makeUser();
  await streaks.insertEvent(event(user, 'k1', { receipt: { result: { score: 90 } } }));
  let runs = 0;
  const seen = await unitOfWork.run(async ({ session }) => {
    runs += 1;
    if (runs === 2) return streaks.findEventByKey({ userId: user._id, eventKey: 'k1', session });
    return streaks.insertEvent(event(user, 'k1', { session }));
  });
  assert.equal(runs, 2);
  assert.deepEqual(seen.receipt, { result: { score: 90 } });
  assert.equal(await streaks.findEventByKey({ userId: user._id, eventKey: 'k2' }), null);
});

test('hoạt động của người không tồn tại là lỗi thật, không chạy lại', async () => {
  await assert.rejects(streaks.insertEvent(event({ _id: 'f'.repeat(24) }, 'k')), { errno: 1452 });
});

test('tóm tắt: tạo một lần dù gọi song song; ghi khớp revision thì cộng dồn, lệch thì null', async () => {
  const { _id: userId } = await makeUser();
  const created = await Promise.all([1, 2, 3].map(() => streaks.ensureSummary({ userId })));
  assert.equal(new Set(created.map((summary) => summary._id)).size, 1);

  const saved = await streaks.casSummary({
    userId, expectedRevision: 0, patch: { current_streak: 1, last_activity_day: '2026-12-28' }, inc: { total_xp: 5, total_active_days: 1 },
  });
  assert.deepEqual([saved.current_streak, saved.total_xp, saved.total_active_days, saved.revision], [1, 5, 1, 1]);
  assert.equal(await streaks.casSummary({ userId, expectedRevision: 0, inc: { total_xp: 5 } }), null);
  assert.equal((await streaks.casSummary({ userId, expectedRevision: 1, inc: { total_xp: 5 } })).total_xp, 10);
});

test('lịch ngày: cộng dồn, ngày legacy có học thật thành studied mà giữ nguồn, băng không hạ ngày đã học', async () => {
  const { _id: userId } = await makeUser();
  const day = (over) => streaks.upsertDay({ userId, dayKey: '2026-12-28', ...over });
  await day({ status: 'legacy', origin: 'legacy_unverified' });
  await day({ status: 'studied', incDirectXp: 5, incReviewCount: 1, incCorrect: 1 });
  await day({ status: 'studied', incDirectXp: 3, incWrong: 1 });
  await day({ status: 'frozen' });
  const saved = await streaks.findDay({ userId, dayKey: '2026-12-28' });
  assert.deepEqual(
    [saved.status, saved.origin, saved.direct_xp, saved.review_count, saved.correct_self_reports, saved.wrong_self_reports],
    ['studied', 'legacy_unverified', 8, 1, 1, 1],
  );
  await assert.rejects(day({ status: 'lạ' }), RangeError);
  await streaks.upsertDay({ userId, dayKey: '2026-12-01', status: 'studied' });
  assert.equal(await streaks.findFirstDayKey({ userId }), '2026-12-01');
  const keys = async (range) => (await streaks.listDays({ userId, ...range })).map((row) => row.day_key);
  assert.deepEqual(await keys({ from: '2026-12-01', to: '2026-12-28' }), ['2026-12-28', '2026-12-01']);
  assert.deepEqual(await keys({ cursor: '2026-12-28' }), ['2026-12-01']);
});

test('nhật ký phân trang bằng cursor hai khoá: các event cùng thời điểm không lặp, không sót', async () => {
  const user = await makeUser();
  for (let index = 0; index < 5; index += 1) await streaks.insertEvent(event(user, `k${index}`));
  await streaks.insertEvent(event(user, 'zero', { xpDelta: 0 }));
  const seen = [];
  let cursor;
  for (;;) {
    const page = await streaks.listEvents({ userId: user._id, cursor, limit: 2, withXpOnly: true });
    seen.push(...page.map((row) => row.event_key));
    if (page.length < 2) break;
    cursor = { occurredAt: page.at(-1).occurred_at, id: page.at(-1)._id };
  }
  assert.deepEqual(seen, ['k4', 'k3', 'k2', 'k1', 'k0']);
  assert.equal((await streaks.listEvents({ userId: user._id, asOf: at('2026-12-01T00:00:00Z') })).length, 0);
});

test('XP theo nguồn, theo kỳ; chưa có gì là 0', async () => {
  const [a, b] = [await makeUser(), await makeUser()];
  const source = { type: 'exercise.submit', sourceId: 's1' };
  await streaks.insertEvent(event(a, '1', { ...source, xpDelta: 5 }));
  await streaks.insertEvent(event(a, '2', { ...source, xpDelta: 7 }));
  await streaks.insertEvent(event(b, '3', { dayKey: '2026-12-01', xpDelta: 9 }));
  assert.equal(await streaks.sourceXp({ userId: a._id, ...source }), 12);
  assert.equal(await streaks.sourceXp({ userId: b._id, ...source }), 0);
  assert.deepEqual(plain(await streaks.sumXpByUserBetween({ fromDay: '2026-12-22', toDay: '2026-12-28' })), [{ _id: a._id, total: 12 }]);
});

test('xếp hạng: XP, rồi chuỗi, rồi id; hạng của tôi khớp vị trí trong danh sách; quản trị viên không xếp hạng', async () => {
  const people = [await makeUser(), await makeUser(), await makeUser(), await makeUser({ VaiTro: 'admin' })];
  const rows = [[50, 1], [80, 2], [80, 2], [999, 9]];
  for (const [index, [total_xp, current_streak]] of rows.entries()) {
    await insert(tables.userStreaks, { user: people[index]._id, total_xp, current_streak });
  }
  const excludeUserIds = await streaks.unrankedUserIds();
  assert.deepEqual(excludeUserIds, [people[3]._id]);
  const top = await streaks.topByTotalXp({ limit: 10, excludeUserIds });
  assert.deepEqual(top.map((row) => row.user), [people[1]._id, people[2]._id, people[0]._id]);
  for (const [index, row] of top.entries()) {
    assert.equal(await streaks.countRankedAbove({
      totalXp: row.total_xp, currentStreak: row.current_streak, id: row._id, excludeUserIds,
    }), index);
  }
  const [shown] = await streaks.findUsersByIds([people[0]._id]);
  assert.deepEqual(Object.keys(shown).sort(), ['HoTen', 'TenDangNhap', '_id']);
});

test('cài đặt mục tiêu: người tạo sau nhận null, ghi lệch revision nhận null', async () => {
  const { _id: userId } = await makeUser();
  assert.equal(await streakSettingsRepository.findByUser({ userId }), null);
  const results = await Promise.all([30, 50].map((daily_goal_xp) => streakSettingsRepository.create({ userId, fields: { daily_goal_xp } })));
  assert.equal(results.filter(Boolean).length, 1);
  const saved = await streakSettingsRepository.cas({ userId, expectedRevision: 1, patch: { reminder_enabled: true } });
  assert.deepEqual([saved.revision, saved.reminder_enabled, saved.reminder_time], [2, true, '20:00']);
  assert.equal(await streakSettingsRepository.cas({ userId, expectedRevision: 1, patch: { reminder_enabled: false } }), null);
});

test('nhiệm vụ ngày đọc nhật ký theo ngày và theo khoảng nửa mở', async () => {
  const user = await makeUser();
  await streaks.insertEvent(event(user, 'a', { dayKey: '2026-12-27' }));
  await streaks.insertEvent(event(user, 'b'));
  await streaks.insertEvent(event(user, 'c', { type: 'lesson.progress' }));
  assert.deepEqual(plain(await quests.eventsOfDay({ userId: user._id, dayKey: '2026-12-27' })), [{ type: 'srs.review', xp_delta: 5 }]);
  assert.deepEqual(await quests.typesBetween({ userId: user._id, fromDay: '2026-12-27', beforeDay: '2026-12-28' }), ['srs.review']);
  assert.equal(await quests.hasEvent({ userId: user._id, eventKey: 'b' }), true);
  assert.equal(await quests.hasEvent({ userId: user._id, eventKey: 'z' }), false);
});

// ------------------------------------------------------ huy hiệu, mục tiêu

const badge = (over) => insert(tables.achievements, {
  name: `B${Math.random()}`, name_vi: 'Huy hiệu', description: 'd', description_vi: 'mô tả', icon: 'i',
  category: 'vocabulary', requirement_type: 'count', requirement_value: 10, ...over,
});

test('từ đã học là hợp của thẻ ôn và "Đã nhớ" trong bài, mỗi từ tính một lần; Kanji cùng định nghĩa', async () => {
  const [user, other, lesson] = [await makeUser(), await makeUser(), await makeLesson()];
  const [both, inReview, inLesson] = [await makeWord(), await makeWord(), await makeWord()];
  const kanji = await makeKanji();
  await card(user, { vocabulary: both._id });
  await card(user, { vocabulary: inReview._id });
  await card(other, { vocabulary: inLesson._id });
  await learn(user, lesson, 'vocabulary', both._id);
  await learn(user, lesson, 'vocabulary', inLesson._id);
  await learn(user, lesson, 'kanji', kanji._id);
  assert.equal(await achievements.countLearnedVocabulary({ userId: user._id }), 3);
  assert.equal(await achievements.countLearnedKanji({ userId: user._id }), 1);
  assert.equal(await achievements.countLearnedKanji({ userId: other._id }), 0);
});

test('bài mẫu câu đã đạt tính mỗi bài một lần, đúng loại và đạt', async () => {
  const user = await makeUser();
  const [grammar, words] = [await makeExercise({ type: 'Ngữ pháp' }), await makeExercise({ type: 'Từ vựng' })];
  const submit = (exercise, is_passed) => insert(tables.exerciseResults, {
    user_id: user._id, exercise_id: exercise._id, score: 80, correct_count: 1, total_questions: 1, is_passed, completed_at: NOW,
  });
  assert.equal(await achievements.countPassedPatternExercises({ userId: user._id }), 0);
  for (const [exercise, passed] of [[grammar, true], [grammar, true], [grammar, false], [words, true]]) await submit(exercise, passed);
  assert.equal(await achievements.countPassedPatternExercises({ userId: user._id }), 1);
  assert.equal(await achievements.countExerciseSubmissions({ userId: user._id }), 4);
});

test('huy hiệu: sắp theo nhóm (chữ) rồi mức; ghi đạt hai lần vẫn một dòng; xoá định nghĩa mất tiến độ', async () => {
  const user = await makeUser();
  const [big, small, xp, off] = [
    await badge({ requirement_value: 50 }), await badge({ requirement_value: 5 }),
    await badge({ category: 'streak' }), await badge({ category: 'kanji', is_active: false }),
  ];
  assert.deepEqual((await achievements.findActive()).map((item) => item._id), [xp._id, small._id, big._id]);
  assert.equal((await achievements.findAll()).length, 4);

  const earn = (achievementId, progress) => achievements.markCompleted({ userId: user._id, achievementId, progress, earnedAt: NOW });
  await earn(small._id, 5);
  await earn(small._id, 6);
  await earn(off._id, 1);
  const own = await achievements.findUserAchievements({ userId: user._id, achievementIds: [small._id] });
  assert.equal(own.length, 1);
  assert.equal(own[0].progress, 6);
  assert.equal(own[0].achievement.name_vi, 'Huy hiệu');
  assert.deepEqual(await achievements.findCompletedAchievementIds({ userId: user._id }), new Set([small._id, off._id]));
  assert.deepEqual(plain(await achievements.countCompletedByCategory(user._id)), [{ _id: 'vocabulary', count: 1 }]);
  assert.deepEqual(plain(await achievements.countActiveByCategory()), [{ _id: 'streak', count: 1 }, { _id: 'vocabulary', count: 2 }]);

  assert.equal((await achievements.updateById(small._id, { xp_reward: 7 })).xp_reward, 7);
  assert.equal(await achievements.updateById('f'.repeat(24), { xp_reward: 7 }), null);
  assert.equal(await achievements.deleteById(small._id), true);
  assert.equal(await achievements.deleteById(small._id), false);
  assert.equal((await db()('user_achievements')).length, 1);
});

test('mục tiêu: ghi hoàn thành một lần và chỉ khi số cần đạt chưa đổi; của người khác thì không chạm tới', async () => {
  const [user, other] = [await makeUser(), await makeUser()];
  const goal = await goals.create({ user: user._id, type: 'kanji', title: 'Đạt 10', target: 10, deadline: null });
  const key = { id: goal._id, userId: user._id };
  assert.equal(goal.completed_at, null);
  assert.equal(await goals.updateOwned({ id: goal._id, userId: other._id, set: { title: 'x' } }), null);
  assert.equal((await goals.updateOwned({ ...key, set: { target: 20 }, onlyIfIncomplete: true })).target, 20);
  assert.equal(await goals.markCompleted({ ...key, target: 10, at: NOW }), false);
  assert.equal((await goals.findIncomplete({ userId: user._id })).length, 1);
  assert.equal(await goals.markCompleted({ ...key, target: 20, at: NOW }), true);
  assert.equal(await goals.markCompleted({ ...key, target: 20, at: NOW }), false);
  assert.equal(await goals.updateOwned({ ...key, set: { target: 30 }, onlyIfIncomplete: true }), null);
  assert.equal(await goals.deleteOwned({ id: goal._id, userId: other._id }), 0);
  assert.equal(await goals.deleteOwned(key), 1);
});

test('nội dung hiện có: Kanji thuộc bài qua bảng nối hoặc khoá ngoại, mỗi chữ một lần', async () => {
  const lesson = await makeLesson();
  const [linked] = [await makeKanji(), await makeKanji()];
  const both = await makeKanji({ lessonId: lesson._id });
  await link('kanji', lesson, linked);
  await link('kanji', lesson, both, 1);
  assert.deepEqual(await goals.countAvailable(), { lessons: 1, kanji: 2 });
});
