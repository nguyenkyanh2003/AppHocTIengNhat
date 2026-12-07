import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler } from '../src/middleware/error.middleware.js';
import { createHanvietRoutes } from '../src/modules/hanviet/hanviet.routes.js';

const ID = '507f1f77bcf86cd799439011';

const buildApp = (service) => {
  const app = express();
  app.use(express.json());
  app.use('/api/hanviet', createHanvietRoutes({
    service,
    authenticate: (req, _res, next) => { req.user = { _id: 'user-1' }; next(); },
  }));
  app.use(errorHandler);
  return app;
};

test('GET /kanji/:id trả họ từ của chữ', async () => {
  const family = { kanji: { id: ID, character: '強', hanviet: 'CƯỜNG', meaning: 'mạnh' }, words: [], traps: [] };
  const calls = [];
  const app = buildApp({ family: async (id) => { calls.push(id); return family; } });

  const response = await request(app).get(`/api/hanviet/kanji/${ID}`);

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { data: family });
  assert.deepEqual(calls, [ID]);
});

test('GET /kanji/:id chặn 400 với id sai định dạng', async () => {
  const app = buildApp({ family: async () => assert.fail('không được gọi service') });
  const response = await request(app).get('/api/hanviet/kanji/abc');
  assert.equal(response.status, 400);
});

test('GET /quiz mặc định N5, 10 câu; trả danh sách kèm tổng số câu', async () => {
  const calls = [];
  const question = { id: 'v1', word: '学校', reading: 'がっこう', hanviet: 'HỌC HIỆU', trap: false, choices: ['a', 'b', 'c', 'd'], answer: 0, explanation: 'x' };
  const app = buildApp({ quiz: async (args) => { calls.push(args); return [question]; } });

  const response = await request(app).get('/api/hanviet/quiz');

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { data: [question], total: 1 });
  assert.deepEqual(calls, [{ level: 'N5', count: 10 }]);
});

test('GET /quiz nhận cấp và số câu; ngoài khoảng 5–20 hay cấp lạ thì 400', async () => {
  const calls = [];
  const app = buildApp({ quiz: async (args) => { calls.push(args); return []; } });

  const ok = await request(app).get('/api/hanviet/quiz?level=N3&count=15');
  assert.equal(ok.status, 200);
  assert.deepEqual(ok.body, { data: [], total: 0 });
  assert.deepEqual(calls, [{ level: 'N3', count: 15 }]);

  for (const query of ['count=50', 'count=2', 'level=N9']) {
    const response = await request(app).get(`/api/hanviet/quiz?${query}`);
    assert.equal(response.status, 400, query);
  }
});
