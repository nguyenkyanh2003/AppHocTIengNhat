import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler, notFoundHandler } from '../src/middleware/error.middleware.js';
import { createListeningRoutes } from '../src/modules/listening/listening.routes.js';
import { ApiError } from '../src/shared/http/api-error.js';

const TRACK = 'x05-1';
const ATTEMPT = '9b2f6c1e-4f0a-4c33-9d55-0a1b2c3d4e5f';
const SUMMARY = { id: TRACK, title_vi: 'Bạn có thích cá không?', book: 'starter', topic: 3 };
const RESULT = { _id: 'r1', track_id: TRACK, score: 80, passed: true };

const recording = (methods) => {
  const calls = [];
  const fake = Object.fromEntries(Object.entries(methods).map(([name, result]) => [name, async (args) => {
    calls.push([name, args]);
    if (result instanceof Error) throw result;
    return result;
  }]));
  return { calls, fake };
};

const buildApp = (service) => {
  const app = express();
  app.use(express.json());
  app.use('/api/listening', createListeningRoutes({
    service,
    authenticate: (req, _res, next) => { req.user = { _id: 'user-1' }; next(); },
  }));
  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
};

test('danh sách bài nghe trả `{ data, total }`, lọc hợp lệ mới tới service; rỗng vẫn 200', async () => {
  const { calls, fake } = recording({ listTracks: [SUMMARY] });
  const app = buildApp(fake);

  assert.deepEqual((await request(app).get('/api/listening/tracks?book=starter&topic=3')).body, { data: [SUMMARY], total: 1 });
  assert.equal((await request(app).get('/api/listening/tracks?book=N5')).status, 400);
  assert.equal((await request(app).get('/api/listening/tracks?topic=cooking')).status, 400);
  assert.equal((await request(app).get('/api/listening/tracks?topic=10')).status, 400);
  assert.deepEqual(calls, [['listTracks', { userId: 'user-1', book: 'starter', topic: 3 }]]);

  const empty = recording({ listTracks: [] }).fake;
  const res = await request(buildApp(empty)).get('/api/listening/tracks');
  assert.equal(res.status, 200);
  assert.deepEqual(res.body, { data: [], total: 0 });
});

test('mở một bài nghe: bọc trong `data`; mã sai 400; không có bài 404', async () => {
  const { calls, fake } = recording({ startSession: { ...SUMMARY, seed: 7, questions: [] } });

  const res = await request(buildApp(fake)).get(`/api/listening/tracks/${TRACK}`);
  assert.equal(res.status, 200);
  assert.equal(res.body.data.seed, 7);
  for (const bad of ['abc', 'x05', 'w05-1', 'x5-1', 'x05-a']) {
    assert.equal((await request(buildApp(fake)).get(`/api/listening/tracks/${bad}`)).status, 400, bad);
  }
  assert.deepEqual(calls, [['startSession', { trackId: TRACK }]]);

  const missing = recording({ startSession: ApiError.notFound('Không tìm thấy bài nghe.') }).fake;
  assert.equal((await request(buildApp(missing)).get(`/api/listening/tracks/${TRACK}`)).status, 404);
});

test('nộp bài: lần đầu 201, gửi lại đúng lượt cũ 200; bài làm sai khuôn 400', async () => {
  const body = { attempt_id: ATTEMPT, seed: 12345, answers: [{ question_id: 'q1', choice: 2 }] };
  const first = recording({ submit: { result: RESULT, replayed: false } });

  const created = await request(buildApp(first.fake)).post(`/api/listening/tracks/${TRACK}/submit`).send(body);
  assert.equal(created.status, 201);
  assert.deepEqual(created.body, { data: RESULT });
  assert.deepEqual(first.calls, [['submit', {
    userId: 'user-1', trackId: TRACK, attemptId: ATTEMPT, seed: 12345, answers: body.answers,
  }]]);

  const replay = recording({ submit: { result: RESULT, replayed: true } }).fake;
  assert.equal((await request(buildApp(replay)).post(`/api/listening/tracks/${TRACK}/submit`).send(body)).status, 200);

  const rejected = recording({ submit: { result: RESULT, replayed: false } });
  for (const bad of [
    { ...body, attempt_id: 'khong-phai-uuid' },
    { ...body, seed: 0 },
    { ...body, answers: [] },
    { ...body, answers: [{ question_id: 'q1', choice: 4 }] },
  ]) {
    assert.equal((await request(buildApp(rejected.fake)).post(`/api/listening/tracks/${TRACK}/submit`).send(bad)).status, 400);
  }
  assert.deepEqual(rejected.calls, []);
});
