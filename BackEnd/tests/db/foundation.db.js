import assert from 'node:assert/strict';
import test from 'node:test';

import { database } from '../../src/shared/db/database.js';
import { isDuplicateKeyError } from '../../src/shared/db/duplicate-key.js';
import { lessonProgress, lessonProgressItems, news, srsCards, users, vocabularies } from '../../src/shared/db/tables.js';
import { unitOfWork } from '../../src/shared/db/unit-of-work.js';
import { insert, makeKanji, makeLesson, makeUser, makeWord, useDatabase } from './support.js';

const db = useDatabase();
const word = (over) => ({ word: 'はし', hiragana: 'はし', meaning: 'cầu', ...over });
const find = (table, names, text) => db()(table.name).where(table.containing(names, text)).then((rows) => rows.map(table.fromRow));

test('ghi rồi đọc lại giữ nguyên kiểu: giờ, đúng/sai, JSON tiếng Nhật', async () => {
  const at = new Date('2026-12-28T17:30:00.123Z');
  const user = await insert(users, { TenDangNhap: 'a', HoTen: 'A', Email: 'a@x.vn', LanDangNhapCuoi: at });
  assert.equal(user.LanDangNhapCuoi.toISOString(), at.toISOString());
  assert.equal(user.soundEnabled, true);
  assert.equal('google_id' in user, false);
  const saved = await insert(vocabularies, word({ examples: [{ japanese: '橋を渡る', vietnamese: 'Qua cầu' }] }));
  assert.deepEqual(saved.examples, [{ japanese: '橋を渡る', vietnamese: 'Qua cầu' }]);
});

test('はし và ハシ là hai từ khác nhau, ghi trùng はし thì báo đúng khoá', async () => {
  await insert(vocabularies, word());
  await insert(vocabularies, word({ word: 'ハシ', hiragana: 'ハシ' }));
  await assert.rejects(insert(vocabularies, word()), (error) =>
    isDuplicateKeyError(error) && isDuplicateKeyError(error, 'uq_vocabularies_word') && !isDuplicateKeyError(error, 'uq_users_email'));
});

test('tìm chứa chữ: không phân biệt hoa thường, ký tự % _ \\ và nháy đơn là chữ thường', async () => {
  const add = (title) => insert(news, { title, content_html: 'x' });
  for (const title of ['Giảm 50% giá', "it's a_b", 'C:\\sách', 'ĐIỆN thoại']) await add(title);
  const titles = async (text) => (await find(news, ['title'], text)).map((item) => item.title);
  assert.deepEqual(await titles('50%'), ['Giảm 50% giá']);
  assert.deepEqual(await titles('%'), ['Giảm 50% giá']);
  assert.deepEqual(await titles('a_b'), ["it's a_b"]);
  assert.deepEqual(await titles("'"), ["it's a_b"]);
  assert.deepEqual(await titles('c:\\S'), ['C:\\sách']);
  assert.deepEqual(await titles('điện'), ['ĐIỆN thoại']);
});

test('tìm trong cột JSON cũng không phân biệt hoa thường', async () => {
  await insert(vocabularies, word({ examples: [{ vietnamese: 'Qua CẦU 50%' }] }));
  assert.equal((await find(vocabularies, ['examples'], 'cầu 50%')).length, 1);
  assert.equal((await find(vocabularies, ['examples'], 'cầu 5_%')).length, 0);
});

test('thẻ ôn và mục đã học trỏ tới đúng một nội dung, đúng loại đã khai', async () => {
  const [user, lesson, vocabulary, kanji] = await Promise.all([makeUser(), makeLesson(), makeWord(), makeKanji()]);
  const refused = (table, doc) => assert.rejects(insert(table, doc), { errno: 3819 });
  const card = { user: user._id, next_review: new Date() };
  await refused(srsCards, { ...card, item_type: 'Vocabulary' });
  await refused(srsCards, { ...card, item_type: 'Vocabulary', kanji: kanji._id });
  await refused(srsCards, { ...card, item_type: 'Kanji', kanji: kanji._id, vocabulary: vocabulary._id });
  await refused(srsCards, { ...card, item_type: 'Kanji', kanji: kanji._id, box: 6 });
  await insert(srsCards, { ...card, item_type: 'Kanji', kanji: kanji._id });

  const progress = await insert(lessonProgress, { user: user._id, lesson: lesson._id, last_studied_at: new Date() });
  await refused(lessonProgressItems, { progress: progress._id });
  await refused(lessonProgressItems, { progress: progress._id, kanji: kanji._id, vocabulary: vocabulary._id });
  await insert(lessonProgressItems, { progress: progress._id, vocabulary: vocabulary._id });
});

test('danh sách rỗng không thành lỗi cú pháp', async () => {
  assert.deepEqual(await db()(news.name).where(news.matching({ _id: [] })), []);
  assert.deepEqual(await db()(news.name).whereNotIn(news.column('_id'), []), []);
});

test('giao dịch hỏng thì không để lại gì; đang trong giao dịch thì mọi lệnh cùng một kết nối', async () => {
  const row = news.newRow({ title: 't', content_html: 'x' });
  await assert.rejects(unitOfWork.run(async ({ session }) => {
    await database.on(session)(news.name).insert(row);
    assert.equal((await database.on(session)(news.name)).length, 1);
    throw new Error('dừng');
  }), /dừng/);
  assert.deepEqual(await db()(news.name), []);
});

test('mất kết nối trước COMMIT thì commit() báo lỗi, không báo thành công giả', async () => {
  const session = await database.begin();
  await session(news.name).insert(news.newRow({ title: 't', content_html: 'x' }));
  const [[{ id }]] = await session.raw('SELECT CONNECTION_ID() AS id');
  await db().raw(`KILL ${Number(id)}`);
  await assert.rejects(session.commit());
  assert.deepEqual(await db()(news.name), []);
});

test('hai giao dịch khoá chéo nhau đều xong nhờ chạy lại', async () => {
  const [a, b] = [await insert(news, { title: 'a', content_html: '0' }), await insert(news, { title: 'b', content_html: '0' })];
  const bump = (first, second) => unitOfWork.run(async ({ session }) => {
    for (const id of [first, second]) {
      await session(news.name).where({ id }).increment('views', 1);
      await new Promise((resolve) => { setTimeout(resolve, 50); });
    }
  });
  await Promise.all([bump(a._id, b._id), bump(b._id, a._id)]);
  assert.deepEqual((await db()(news.name)).map((row) => row.views), [2, 2]);
});
