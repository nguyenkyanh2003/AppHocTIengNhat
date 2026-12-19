import assert from 'node:assert/strict';
import test from 'node:test';
import request from 'supertest';

import app from '../src/app.js';

test('root API metadata remains available', async () => {
  const response = await request(app).get('/');

  assert.equal(response.status, 200);
  assert.equal(response.body.version, '1.0.0');
  assert.equal(response.body.message, 'API Mixi · Ứng dụng hỗ trợ học tiếng Nhật');
});

test('unknown API path keeps the existing 404 contract', async () => {
  const response = await request(app).get('/definitely-missing');

  assert.equal(response.status, 404);
  assert.deepEqual(response.body, { message: 'API không tồn tại' });
});


test('cac duong tu cap thuong da bien mat khoi app that', async () => {
  // Không phải chỉ gỡ khỏi router rời: kiểm trên chính app đã lắp đủ route.
  for (const [method, path] of [
    ['post', '/api/streak/add-xp'],
    ['post', '/api/streak/test/reset-yesterday'],
    ['get', '/api/streak/test/debug'],
    ['post', '/api/achievement/update-progress'],
  ]) {
    const response = await request(app)[method](path).send({});
    assert.equal(response.status, 404, `${method.toUpperCase()} ${path} phải 404`);
    assert.deepEqual(response.body, { message: 'API không tồn tại' });
  }
});

/**
 * Route không màn hình nào gọi, đã gỡ ở đợt 0 (spec one-style §6.1).
 *
 * Mỗi path được chọn sao cho **không** khớp route tham số nào còn lại, nên phải
 * ra đúng 404 của notFoundHandler — không tới middleware auth hay handler nào.
 */
const REMOVED_ROUTES = [
  // chat
  ['post', '/api/group-chat/507f1f77bcf86cd799439011'],
  ['get', '/api/group-chat/507f1f77bcf86cd799439011'],
  // jlpt
  ['get', '/api/jlpt/admin/all'],
  ['get', '/api/jlpt/history/me'],
  ['post', '/api/jlpt/submit/507f1f77bcf86cd799439011'],
  // exercise
  ['get', '/api/exercise/check-answers/507f1f77bcf86cd799439011'],
  ['post', '/api/exercise/upload/507f1f77bcf86cd799439011'],
  ['post', '/api/exercise/questions/507f1f77bcf86cd799439011'],
  ['get', '/api/exercise/type/multiple_choice'], // one-style
  // progress
  ['get', '/api/progress/study-time'],
  ['delete', '/api/progress/admin/bulk/delete'],
  ['post', '/api/progress/lesson/507f1f77bcf86cd799439011/update'],
  // transactions
  ['get', '/api/transactions/my-transactions'],
  ['post', '/api/transactions/admin/507f1f77bcf86cd799439011/refund'],
  ['get', '/api/transactions/admin/stats/overview'],
  // notifications
  ['get', '/api/notifications/admin/all'],
  ['delete', '/api/notifications/clear/read'],
  // news
  ['get', '/api/news/admin/stats'],
  ['delete', '/api/news'],
  // notebook
  ['get', '/api/notebook/admin/all'],
  ['get', '/api/notebook/tags/all'], // one-style đợt 4
  ['delete', '/api/notebook'], // one-style đợt 4
  // reports
  ['put', '/api/report/admin/507f1f77bcf86cd799439011/priority'],
  ['delete', '/api/report/507f1f77bcf86cd799439011'], // one-style đợt 4
  // settings (one-style đợt 4)
  ['patch', '/api/settings/theme'],
  // study-groups: gỡ cả module (thay bằng luyện nghe)
  ['get', '/api/group/admin/all'],
  ['get', '/api/group/me'],
  ['post', '/api/group/join/507f1f77bcf86cd799439011'],
  // users
  ['get', '/api/users/me'],
  ['post', '/api/users/admin/users'],
  ['delete', '/api/users/admin/users'], // one-style
  // grammar
  ['get', '/api/grammar/popular/N5'],
  // kanji (one-style)
  ['get', '/api/kanji/level/N5'],
  ['get', '/api/kanji/lesson/507f1f77bcf86cd799439011'],
  // vocabulary
  ['get', '/api/vocabulary/random/practice'],
  ['post', '/api/vocabulary/learn/507f1f77bcf86cd799439011'],
  // lessons
  ['get', '/api/lesson/type/ngu-phap'],
  ['patch', '/api/lesson/507f1f77bcf86cd799439011'],
  ['get', '/api/lesson/level/N5'], // one-style
  ['post', '/api/lesson/507f1f77bcf86cd799439011/duplicate'], // one-style
  // lesson-progress (one-style)
  ['get', '/api/lesson-progress/stats'],
  ['get', '/api/lesson-progress/level/N5'],
];

test('route không còn consumer đã bị gỡ khỏi app thật', async () => {
  for (const [method, path] of REMOVED_ROUTES) {
    const response = await request(app)[method](path).send({});
    assert.equal(response.status, 404, `${method.toUpperCase()} ${path} phải 404`);
    assert.deepEqual(response.body, { message: 'API không tồn tại' });
  }
});
