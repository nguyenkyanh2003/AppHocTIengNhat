import assert from 'node:assert/strict';
import test from 'node:test';

import { createNewsService } from '../src/modules/news/news.service.js';

const ID = '507f1f77bcf86cd799439011';

const fakeRepository = (results = {}) => {
  const calls = [];
  const repository = new Proxy({}, {
    get: (_target, name) => async (args) => {
      calls.push([name, args]);
      return results[name];
    },
  });
  return { calls, repository };
};

test('danh sách mới nhất trước, lọc cấp độ, phân trang', async () => {
  const { calls, repository } = fakeRepository({ findPage: [{ title: 'Tin' }], count: 12 });

  const result = await createNewsService({ repository }).list({ page: 2, limit: 5, level: 'N4' });

  assert.deepEqual(result, { items: [{ title: 'Tin' }], total: 12, page: 2, limit: 5 });
  assert.deepEqual(calls, [
    ['findPage', { filter: { level: 'N4', search: undefined }, skip: 5, limit: 5 }],
    ['count', { level: 'N4', search: undefined }],
  ]);
});

test('chi tiết chỉ đọc, không cộng lượt xem; không có là 404', async () => {
  const found = fakeRepository({ findById: { _id: ID } });
  assert.deepEqual(await createNewsService(found).getDetail(ID), { _id: ID });
  assert.deepEqual(found.calls, [['findById', ID]]);

  await assert.rejects(createNewsService(fakeRepository({ findById: null })).getDetail(ID), { status: 404 });
});

test('tin liên quan cùng cấp độ, không gồm chính bài đang đọc; bài không cấp độ đi với bài không cấp độ', async () => {
  const { calls, repository } = fakeRepository({ findLevel: { level: 'N3' }, findRelated: [{ title: 'Khác' }] });

  assert.deepEqual(await createNewsService({ repository }).related({ id: ID, limit: 3 }), [{ title: 'Khác' }]);
  assert.deepEqual(calls[1], ['findRelated', { excludeId: ID, level: 'N3', limit: 3 }]);

  const noLevel = fakeRepository({ findLevel: {}, findRelated: [] });
  await createNewsService(noLevel).related({ id: ID, limit: 3 });
  assert.equal(noLevel.calls[1][1].level, null);

  await assert.rejects(createNewsService(fakeRepository({ findLevel: null })).related({ id: ID, limit: 3 }), { status: 404 });
});
