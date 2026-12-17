import assert from 'node:assert/strict';
import test from 'node:test';

import { createLessonContentRepository } from '../src/modules/lessons/lesson-content.repository.js';

const TX = { session: 'tx' };

const build = () => {
  const calls = [];
  const record = (name) => async (...args) => { calls.push([name, ...args]); };
  const content = createLessonContentRepository({
    Lesson: { updateOne: record('updateOne'), updateMany: record('updateMany') },
  });
  return { calls, content };
};

test('chuyển bài: gỡ khỏi bài cũ rồi thêm vào bài mới, trong cùng transaction', async () => {
  const { calls, content } = build();

  await content.move({ kind: 'grammar', id: 'g1', from: 'l1', to: 'l2', ...TX });

  assert.deepEqual(calls, [
    ['updateMany', { grammars: 'g1', _id: 'l1' }, { $pull: { grammars: 'g1' } }, TX],
    ['updateOne', { _id: 'l2', 'grammars.0': { $exists: true } }, { $addToSet: { grammars: { $each: ['g1'] } } }, TX],
  ]);
});

test('bài có mảng rỗng được bỏ qua: thêm một phần tử sẽ che mất nội dung đang đọc theo khoá ngoại', async () => {
  const { calls, content } = build();

  await content.attach({ kind: 'kanji', ids: ['k1'], lessonId: 'l1', ...TX });

  assert.deepEqual(calls[0][1], { _id: 'l1', 'kanjis.0': { $exists: true } });
});

test('giữ nguyên bài thì không gỡ; không có bài nào thì không ghi gì; detach không nêu bài là gỡ khỏi mọi bài', async () => {
  const { calls, content } = build();

  await content.move({ kind: 'vocabulary', id: 'v1', from: 'l1', to: 'l1', ...TX });
  assert.deepEqual(calls.map(([name]) => name), ['updateOne']);

  await content.move({ kind: 'vocabulary', id: 'v1', from: null, to: null, ...TX });
  assert.equal(calls.length, 1);

  await content.detach({ kind: 'vocabulary', id: 'v1', ...TX });
  assert.deepEqual(calls.at(-1)[1], { vocabularies: 'v1' });
});
