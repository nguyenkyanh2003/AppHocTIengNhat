import assert from 'node:assert/strict';
import test from 'node:test';

import { flashcardRepository as decks } from '../../src/modules/flashcards/flashcard.repository.js';
import { notebookRepository as notes } from '../../src/modules/notebook/notebook.repository.js';
import { notificationRepository as notifications } from '../../src/modules/notifications/notification.repository.js';
import { reportRepository as reports } from '../../src/modules/reports/report.repository.js';
import { transactionRepository as payments } from '../../src/modules/transactions/transaction.repository.js';
import { isDuplicateKeyError } from '../../src/shared/db/duplicate-key.js';
import { unitOfWork } from '../../src/shared/db/unit-of-work.js';
import { makeUser, useDatabase } from './support.js';

const db = useDatabase();
const NONE = 'f'.repeat(24);
const plain = (rows) => rows.map((row) => ({ ...row }));
const pause = () => new Promise((resolve) => { setTimeout(resolve, 5); });
const PAGE = { skip: 0, limit: 10 };

test('bộ thẻ: thêm thẻ vào cuối, sửa, xoá; số thẻ luôn khớp; bộ vừa sửa lên đầu', async () => {
  const { _id: userId } = await makeUser();
  const deck = await decks.create({ user: userId, title: 'Động từ' });
  assert.deepEqual([deck.cards, deck.total_cards, deck.category, deck.is_public, deck.tags, deck.parent], [[], 0, 'custom', false, [], null]);
  await pause();
  const other = await decks.create({ user: userId, title: 'Danh từ' });
  const ids = [deck._id, other._id];
  const order = async () => (await decks.findPage({ ids, ...PAGE })).map((item) => item._id);
  assert.deepEqual(await order(), [other._id, deck._id]);

  await pause();
  const key = { id: deck._id, userId };
  await Promise.all(['a', 'b', 'c'].map((front) => decks.pushCard({ ...key, card: { front, back: front, front_subtext: null } })));
  const filled = await decks.findOwned(key);
  assert.deepEqual([filled.total_cards, filled.cards.map((card) => card.order)], [3, [0, 1, 2]]);
  assert.equal('front_subtext' in filled.cards[0], false);
  assert.deepEqual(await order(), [deck._id, other._id]);

  const [first, second] = filled.cards;
  assert.equal((await decks.updateCard({ ...key, cardId: first._id, changes: { back: 'mới' } })).cards[0].back, 'mới');
  assert.deepEqual((await decks.pullCard({ ...key, cardId: first._id })).cards[0]._id, second._id);
  assert.equal(await decks.pullCard({ ...key, cardId: first._id }), null);
  assert.equal(await decks.updateCard({ id: other._id, userId, cardId: second._id, changes: { back: 'x' } }), null);
  assert.equal((await decks.findCards([other._id, deck._id]))[1].cards.length, 2);
});

test('bộ thẻ: người khác chỉ xem được bộ công khai và không sửa được; xoá bộ cha mất cả bộ con', async () => {
  const [{ _id: owner }, { _id: guest }] = [await makeUser(), await makeUser()];
  const parent = await decks.create({ user: owner, title: 'Cha', is_public: true });
  const child = await decks.create({ user: owner, title: 'Con', parent: parent._id });
  assert.equal((await decks.findVisible({ id: parent._id, userId: guest })).title, 'Cha');
  assert.equal(await decks.findVisible({ id: child._id, userId: guest }), null);
  assert.equal(await decks.updateOwned({ id: parent._id, userId: guest, set: { title: 'x' } }), null);
  assert.equal(await decks.pushCard({ id: parent._id, userId: guest, card: { front: 'a', back: 'b' } }), null);
  assert.deepEqual(await decks.countStudy({ id: parent._id, userId: guest }), { study_count: 1 });
  assert.equal(await decks.countStudy({ id: child._id, userId: guest }), null);
  assert.deepEqual((await decks.findOutline({ userId: owner, publicOnly: true })).map((deck) => deck._id), [parent._id]);
  assert.deepEqual((await decks.findOutline({ userId: owner })).map((deck) => [deck.title, deck.parent, deck.total_cards]), [['Cha', null, 0], ['Con', parent._id, 0]]);
  await decks.deleteOwned({ ids: [parent._id], userId: guest });
  assert.equal((await decks.findOutline({ userId: owner })).length, 2);
  await decks.deleteOwned({ ids: [parent._id], userId: owner });
  assert.equal((await db()('flashcard_decks')).length, 0);
});

test('bộ thẻ: sửa thẻ vướng khoá chéo với giao dịch khác thì tự chạy lại, không báo lỗi', async () => {
  const { _id: userId } = await makeUser();
  const [deck, other] = [await decks.create({ user: userId, title: 'Một' }), await decks.create({ user: userId, title: 'Hai' })];
  const { cards: [card] } = await decks.pushCard({ id: deck._id, userId, card: { front: 'a', back: 'b' } });
  for (let index = 0; index < 20; index += 1) await decks.pushCard({ id: other._id, userId, card: { front: `${index}`, back: 'x' } });

  // Giao dịch kia đã sửa nhiều dòng hơn, nên khi khoá chéo MySQL huỷ bên sửa thẻ. TiDB thì
  // huỷ bên khép vòng chờ, tức là giao dịch kia. Bên nào thua, việc sửa thẻ vẫn phải xong.
  const rival = await db().transaction();
  await rival('flashcards').whereIn('deck_id', [deck._id, other._id]).update({ front_subtext: 'x' });
  const editing = decks.updateCard({ id: deck._id, userId, cardId: card._id, changes: { back: 'mới' } });
  const outcome = editing.then((value) => ({ value }), (error) => ({ error }));
  await new Promise((resolve) => { setTimeout(resolve, 300); });
  const rivalError = await rival('flashcard_decks').where({ id: deck._id }).forUpdate().first('id').then(() => null, (failure) => failure);
  if (rivalError) assert.equal(rivalError.code, 'ER_LOCK_DEADLOCK');
  await (rivalError ? rival.rollback() : rival.commit());
  const { value, error } = await outcome;
  assert.equal(error, undefined);
  assert.equal(value.cards[0].back, 'mới');
});

test('sổ tay: của chính mình, lọc theo loại, tìm nguyên văn trong tiêu đề hoặc nội dung', async () => {
  const [{ _id: userId }, { _id: other }] = [await makeUser(), await makeUser()];
  const note = await notes.create({ user_id: userId, title: 'Học C++', content: 'x', type: 'general' });
  await notes.create({ user_id: userId, title: 'Khác', content: 'về c++', type: 'kanji', tags: ['a'] });
  await notes.create({ user_id: other, title: 'C++', content: 'x' });
  assert.equal(await notes.count({ user_id: userId, search: 'C++', type: undefined }), 2);
  assert.deepEqual((await notes.findPage({ filter: { user_id: userId, search: 'C++', type: 'kanji' }, ...PAGE })).map((item) => item.tags), [['a']]);
  assert.equal(await notes.updateOwned({ id: note._id, userId: other, set: { title: 'x' } }), null);
  assert.equal((await notes.updateOwned({ id: note._id, userId, set: { title: 'Mới' } })).content, 'x');
  assert.equal(await notes.deleteOwned({ id: note._id, userId: other }), false);
  assert.equal(await notes.deleteOwned({ id: note._id, userId }), true);
});

test('thông báo: đọc lại không đổi giờ đọc đầu, đếm đúng, không chạm của người khác', async () => {
  const [{ _id: recipient }, { _id: other }] = [await makeUser(), await makeUser()];
  const sent = await notifications.create({ recipient, sender: null, title: 't', message: 'm', data: { xp: 5 }, type: 'ACHIEVEMENT' });
  assert.deepEqual([sent.data, sent.is_read, sent.read_at], [{ xp: 5 }, false, null]);
  await notifications.insertMany([{ recipient, title: 'b', message: 'm' }, { recipient: other, title: 'c', message: 'm' }]);
  const readAt = new Date('2026-12-28T00:00:00Z');
  assert.equal(await notifications.markRead({ id: sent._id, recipient: other, readAt }), null);
  assert.equal((await notifications.markRead({ id: sent._id, recipient, readAt })).read_at.toISOString(), readAt.toISOString());
  assert.equal(await notifications.markRead({ id: sent._id, recipient, readAt: new Date() }), null);
  assert.equal(await notifications.count({ recipient, is_read: false }), 1);
  assert.equal((await notifications.findPage({ filter: { recipient, type: 'ACHIEVEMENT' }, ...PAGE })).length, 1);
  assert.equal(await notifications.markAllRead({ recipient, readAt }), 1);
  assert.equal(await notifications.markAllRead({ recipient, readAt }), 0);
  assert.equal(await notifications.deleteOwned({ id: sent._id, recipient: other }), 0);
  assert.equal(await notifications.deleteOwned({ id: sent._id, recipient }), 1);
});

test('thông báo cấp huy hiệu ghi trong giao dịch: giao dịch hỏng thì không còn', async () => {
  const { _id: recipient } = await makeUser();
  await assert.rejects(unitOfWork.run(async ({ session }) => {
    assert.equal((await notifications.create({ recipient, title: 't', message: 'm' }, { session })).title, 't');
    throw new Error('huỷ');
  }), /huỷ/);
  assert.equal(await notifications.count({ recipient }), 0);
});

test('gửi tất cả chỉ tới người học chưa bị khoá hay cấm', async () => {
  const people = [await makeUser(), await makeUser({ TrangThai: 'inactive' })];
  await makeUser({ VaiTro: 'admin' });
  await makeUser({ TrangThai: 'locked' });
  await makeUser({ TrangThai: 'banned' });
  assert.deepEqual((await notifications.findBroadcastRecipientIds()).sort(), people.map((user) => user._id).sort());
  assert.equal(await notifications.userExists(people[0]._id), true);
  assert.equal(await notifications.userExists(NONE), false);
});

test('báo cáo: quản trị thấy người gửi, người gửi thấy mã; thời gian xử lý trung bình tính bằng ms', async () => {
  const user = await makeUser();
  const report = await reports.create({ user_id: user._id, type: 'bug', title: 't', description: 'd' });
  assert.deepEqual([report.status, report.priority, report.user_id], ['pending', 'medium', user._id]);
  await reports.create({ user_id: user._id, type: 'content', title: 't2', description: 'd' });
  assert.equal((await reports.stats()).avgResolutionMs, null);
  const resolved = await reports.updateStatus({ id: report._id, set: { status: 'resolved', resolved_at: new Date(report.createdAt.getTime() + 90_000) } });
  assert.deepEqual(resolved.user_id, { _id: user._id, HoTen: user.HoTen, Email: user.Email, TenDangNhap: user.TenDangNhap });
  const stats = await reports.stats();
  assert.deepEqual([stats.total, stats.avgResolutionMs, stats.recentReports.length], [2, 90_000, 2]);
  assert.deepEqual(plain(stats.byStatus), [{ _id: 'pending', count: 1 }, { _id: 'resolved', count: 1 }]);
  assert.equal((await reports.findPage({ filter: { user_id: user._id, status: 'pending' }, ...PAGE, withUser: false }))[0].user_id, user._id);
  assert.equal(await reports.updateStatus({ id: NONE, set: { status: 'rejected' } }), null);
  assert.equal(await reports.deleteById(report._id), true);
  assert.equal(await reports.deleteById(report._id), false);
});

test('giao dịch: hai quản trị viên cùng duyệt thì một người thắng; doanh thu chỉ cộng VND đã hoàn thành', async () => {
  const user = await makeUser();
  const pay = (over) => payments.create({ user: user._id, type: 'DEPOSIT', amount: 50_000, status: 'pending', ...over });
  const pending = await pay({ payment_ref_id: 'R1' });
  await assert.rejects(pay({ payment_ref_id: 'R1' }), (error) => isDuplicateKeyError(error));
  await pay({ currency: 'GEM', status: 'completed', amount: 9 });
  await pay({});
  const from = ['pending', 'processing'];
  const results = await Promise.all(['completed', 'failed'].map((status) => payments.updateStatus({ id: pending._id, from, set: { status } })));
  assert.equal(results.filter(Boolean).length, 1);
  assert.equal(results.find(Boolean).user.TenDangNhap, user.TenDangNhap);
  await db()('transactions').where({ id: pending._id }).update({ status: 'completed' });
  assert.deepEqual(await payments.updateStatus({ id: pending._id, from: [], set: { status: 'pending' } }), null);
  assert.equal(await payments.exists(pending._id), true);
  const stats = await payments.stats();
  assert.deepEqual([stats.total, stats.revenue], [3, 50_000]);

  const day = (text) => new Date(text);
  await db()('transactions').where({ id: pending._id }).update({ created_at: day('2026-01-01T00:00:00Z') });
  const count = (filter) => payments.count(filter);
  assert.equal(await count({ createdTo: day('2026-01-01T00:00:00Z'), createdFrom: undefined, status: undefined }), 1);
  assert.equal(await count({ createdFrom: day('2026-06-01T00:00:00Z'), user: user._id }), 2);
});
