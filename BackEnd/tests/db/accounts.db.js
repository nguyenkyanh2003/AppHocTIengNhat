import assert from 'node:assert/strict';
import test from 'node:test';

import { settingsRepository } from '../../src/modules/settings/settings.repository.js';
import { authSessionRepository as sessions } from '../../src/modules/users/auth-session.repository.js';
import { userRepository as repository } from '../../src/modules/users/user.repository.js';
import { isDuplicateKeyError } from '../../src/shared/db/duplicate-key.js';
import * as tables from '../../src/shared/db/tables.js';
import { insert, makeExercise, makeKanji, makeLesson, makeUser, makeWord, useDatabase } from './support.js';

const db = useDatabase();
const soon = () => new Date(Date.now() + 60_000);
const count = async (table) => (await db()(table.name)).length;

test('hồ sơ công khai không có mật khẩu và version phiên, có settings và NgayTao', async () => {
  const { _id } = await makeUser({ TenDangNhap: 'bo', NgaySinh: new Date('2004-05-06T00:00:00Z') });
  const user = await repository.findPublicById(_id);
  assert.equal('MatKhau' in user || 'tokenVersion' in user, false);
  assert.deepEqual(user.settings, { notificationsEnabled: true, soundEnabled: true, vibrateEnabled: true, language: 'vi', theme: 'light' });
  assert.deepEqual(user.NgayTao, user.createdAt);
  assert.equal(user.NgaySinh.toISOString(), '2004-05-06T00:00:00.000Z');
  assert.equal(await repository.findPublicById('f'.repeat(24)), null);
});

test('người dùng cho bước xác thực có tokenVersion nhưng không có mật khẩu', async () => {
  const { _id } = await makeUser();
  const user = await repository.findForAuthentication(_id);
  assert.equal(user.tokenVersion, 0);
  assert.equal('MatKhau' in user, false);
});

test('trùng tên đăng nhập và trùng email báo đúng khoá', async () => {
  await makeUser({ TenDangNhap: 'a', Email: 'a@x.vn' });
  await assert.rejects(repository.create({ TenDangNhap: 'a', HoTen: 'B', Email: 'b@x.vn' }), (error) => isDuplicateKeyError(error, 'uq_users_username'));
  await assert.rejects(repository.create({ TenDangNhap: 'b', HoTen: 'B', Email: 'a@x.vn' }), (error) => isDuplicateKeyError(error, 'uq_users_email'));
  assert.equal(await repository.usernameTaken('a'), true);
  assert.equal(await repository.usernameTaken('A'), false);
});

test('emailTaken bỏ qua chính người đang sửa', async () => {
  const user = await makeUser({ Email: 'a@x.vn' });
  assert.equal(await repository.emailTaken({ email: 'a@x.vn' }), true);
  assert.equal(await repository.emailTaken({ email: 'a@x.vn', excludeId: user._id }), false);
});

test('token đặt lại mật khẩu chỉ dùng được một lần, kể cả khi hai request đến cùng lúc', async () => {
  const { _id: id } = await makeUser();
  const results = await Promise.all(['x', 'y'].map((passwordHash) =>
    repository.replacePasswordIfVersionMatches({ id, expectedVersion: 0, passwordHash })));
  assert.equal(results.filter(Boolean).length, 1);
  const user = await repository.findById(id);
  assert.equal(user.tokenVersion, 1);
  assert.equal(user.MatKhau, results.find(Boolean).MatKhau);
});

test('nối Google chỉ khi tài khoản chưa nối với ai', async () => {
  const { _id: id } = await makeUser();
  assert.equal((await repository.linkGoogle({ id, googleId: 'g1' })).google_id, 'g1');
  assert.equal(await repository.linkGoogle({ id, googleId: 'g2' }), null);
  assert.equal((await repository.findByGoogleId('g1'))._id, id);
});

test('danh sách quản trị lọc theo từ khoá nguyên văn, vai trò; mới nhất trước', async () => {
  await makeUser({ HoTen: 'Nguyễn 100%', createdAt: new Date('2026-01-01') });
  await makeUser({ HoTen: 'Trần', VaiTro: 'admin', createdAt: new Date('2026-02-01') });
  const names = async (filter) => (await repository.findPage({ filter, skip: 0, limit: 10 })).map((user) => user.HoTen);
  assert.deepEqual(await names({}), ['Trần', 'Nguyễn 100%']);
  assert.deepEqual(await names({ search: '100%' }), ['Nguyễn 100%']);
  assert.deepEqual(await names({ search: 'NGUYỄN' }), ['Nguyễn 100%']);
  assert.deepEqual(await names({ VaiTro: 'admin', search: undefined }), ['Trần']);
  assert.equal(await repository.count({ search: 'x.vn' }), 2);
});

test('thống kê đếm theo từng giá trị, người chưa đăng nhập lần nào xếp cuối', async () => {
  const old = await makeUser({ TrinhDo: 'N5', LanDangNhapCuoi: new Date('2026-01-01') });
  const recent = await makeUser({ TrinhDo: 'N3', LanDangNhapCuoi: new Date('2026-02-01') });
  const never = await makeUser({ TrinhDo: 'N3', VaiTro: 'admin' });
  const stats = await repository.stats();
  assert.equal(stats.totalUsers, 3);
  assert.deepEqual(stats.byRole.map((row) => ({ ...row })), [{ _id: 'admin', count: 1 }, { _id: 'user', count: 2 }]);
  assert.deepEqual(stats.byLevel.map((row) => ({ ...row })), [{ _id: 'N3', count: 2 }, { _id: 'N5', count: 1 }]);
  assert.deepEqual(stats.activeUsers.map((user) => user._id), [recent._id, old._id, never._id]);
});

test('streak lúc đăng nhập: chưa học là 0, chuỗi còn hiệu lực giữ nguyên, đã đứt hiện 0 mà không bị ghi đè', async () => {
  const now = new Date('2026-12-28T05:00:00Z');
  const [fresh, active, broken] = [await makeUser(), await makeUser(), await makeUser()];
  const streak = { current_streak: 5, longest_streak: 9, total_xp: 120 };
  await insert(tables.userStreaks, { user: active._id, last_activity_day: '2026-12-27', ...streak });
  await insert(tables.userStreaks, { user: broken._id, last_activity_day: '2026-12-20', ...streak });

  assert.deepEqual(await repository.readStreakSummary(fresh._id, now), { current: 0, longest: 0, total_xp: 0, is_new_day: false, streak_broken: false });
  assert.equal((await repository.readStreakSummary(active._id, now)).current, 5);
  assert.deepEqual(await repository.readStreakSummary(broken._id, now), { current: 0, longest: 9, total_xp: 120, is_new_day: false, streak_broken: true });
  assert.equal((await db()('user_streaks').where({ user_id: broken._id }).first()).current_streak, 5);
  assert.equal(await count(tables.userStreaks), 2);

  const summaries = await repository.streakSummaries({ userIds: [fresh._id, active._id, broken._id], now });
  assert.deepEqual([...summaries], [[active._id, { total_xp: 120, current_streak: 5 }], [broken._id, { total_xp: 120, current_streak: 0 }]]);
});

test('xoá tài khoản xoá mọi dữ liệu của người đó, giữ dữ liệu của người khác và nội dung học', async () => {
  const [user, other] = [await makeUser(), await makeUser()];
  const [lesson, word, kanji, exercise] = [await makeLesson(), await makeWord(), await makeKanji(), await makeExercise()];
  const at = new Date();
  for (const { _id } of [user, other]) {
    await insert(tables.authSessions, { user: _id, refresh_token_hash: _id, expires_at: soon() });
    await insert(tables.srsCards, { user: _id, item_type: 'Vocabulary', vocabulary: word._id, next_review: at });
    const progress = await insert(tables.lessonProgress, { user: _id, lesson: lesson._id, last_studied_at: at });
    await insert(tables.lessonProgressItems, { progress: progress._id, kanji: kanji._id });
    const result = await insert(tables.exerciseResults, {
      user_id: _id, exercise_id: exercise._id, score: 50, correct_count: 1, total_questions: 2, is_passed: false, completed_at: at,
    });
    await insert(tables.exerciseResultAnswers, { result: result._id, position: 0, question_id: exercise.questions[0]._id, is_correct: false });
    await insert(tables.userStreaks, { user: _id });
    const deck = await insert(tables.flashcardDecks, { user: _id, title: 'Bộ', created_at: at, updated_at: at });
    await insert(tables.flashcards, { deck: deck._id, front: 'a', back: 'b', created_at: at });
    await insert(tables.reports, { user_id: _id, type: 'bug', title: 't', description: 'd' });
  }
  await insert(tables.notifications, { recipient: other._id, sender: user._id, title: 't', message: 'm' });

  const removed = await repository.deleteById(user._id);
  assert.equal(removed._id, user._id);
  assert.equal('MatKhau' in removed, false);
  for (const table of [
    tables.users, tables.authSessions, tables.srsCards, tables.lessonProgress, tables.lessonProgressItems, tables.exerciseResults,
    tables.exerciseResultAnswers, tables.userStreaks, tables.flashcardDecks, tables.flashcards, tables.reports, tables.notifications,
  ]) assert.equal(await count(table), 1, table.name);
  assert.equal((await db()('notifications').first()).sender_id, null);
  assert.equal(await count(tables.vocabularies), 1);
  assert.equal(await repository.deleteById(user._id), null);
});

test('cài đặt: đọc năm trường, chỉ ghi trường được gửi, tài khoản không còn là null', async () => {
  const { _id: userId } = await makeUser();
  assert.deepEqual(await settingsRepository.saveSettings({ userId, settings: { theme: 'dark', soundEnabled: false } }), {
    notificationsEnabled: true, soundEnabled: false, vibrateEnabled: true, language: 'vi', theme: 'dark',
  });
  assert.equal(await settingsRepository.findSettings('f'.repeat(24)), null);
  assert.equal(await settingsRepository.saveSettings({ userId: 'f'.repeat(24), settings: { theme: 'dark' } }), null);
});

const openSession = async (over = {}) => {
  const user = await makeUser();
  return sessions.create({ userId: user._id, tokenHash: `token-${user._id}`, expiresAt: soon(), ...over });
};

test('hai request cùng đổi một refresh token thì đúng một request thắng', async () => {
  const session = await openSession();
  const at = new Date();
  const rotate = (toHash) => sessions.rotate({
    id: session._id, fromHash: session.refresh_token_hash, toHash, previousHash: session.refresh_token_hash,
    previousRetiredAt: at, supersededHash: null, expiresAt: soon(), at,
  });
  const results = await Promise.all([rotate('n1'), rotate('n2')]);
  assert.equal(results.filter(Boolean).length, 1);
  const [won] = results.filter(Boolean);
  assert.equal(won.rotation, 1);
  assert.equal((await sessions.findByRetiredHash(session.refresh_token_hash))._id, session._id);
  assert.equal((await sessions.findByTokenHash(won.refresh_token_hash))._id, session._id);
});

test('đăng xuất đóng phiên bằng token đã nghỉ, chỉ một lần; phiên khác vẫn sống', async () => {
  const session = await openSession();
  const other = await sessions.create({ userId: session.user, tokenHash: 'other', expiresAt: soon() });
  await db()('auth_sessions').where({ id: session._id }).update({ previous_token_hash: 'old' });
  const at = new Date('2026-12-28T00:00:00Z');
  await sessions.revokeByTokenHash({ hash: 'old', reason: 'logout', at });
  await sessions.revoke({ id: session._id, reason: 'password_changed', at: new Date() });
  const row = await db()('auth_sessions').where({ id: session._id }).first();
  assert.equal(row.revoked_reason, 'logout');
  assert.equal(row.revoked_at.toISOString(), at.toISOString());
  assert.equal((await sessions.findById(other._id)).revoked_at, null);
  await sessions.revokeAllForUser({ userId: session.user, reason: 'password_changed', at });
  assert.notEqual((await sessions.findById(other._id)).revoked_at, null);
});

test('mở phiên mới dọn phiên hết hạn của chính người đó; mã phiên lạ là null', async () => {
  const session = await openSession({ expiresAt: new Date(Date.now() - 1000) });
  await sessions.create({ userId: session.user, tokenHash: 'new', expiresAt: soon() });
  assert.equal(await sessions.findById(session._id), null);
  assert.equal(await sessions.findById('không phải mã'), null);
});
