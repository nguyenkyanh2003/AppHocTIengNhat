import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler } from '../src/middleware/error.middleware.js';
import { ApiError } from '../src/shared/http/api-error.js';
import { createQuestRoutes } from '../src/modules/quests/quest.routes.js';

const VIEW = {
  day: '2026-12-03',
  quests: [
    { id: 'lesson_items', title: 'Học 5 mục trong bài', progress: 5, goal: 5, completed: true },
    { id: 'exercise', title: 'Làm 1 bài tập', progress: 1, goal: 1, completed: true },
    { id: 'xp_goal', title: 'Đạt 20 XP hôm nay', progress: 20, goal: 20, completed: true },
  ],
  reward_xp: 20,
  all_completed: true,
  claimed: false,
};

const buildApp = (service) => {
  const app = express();
  app.use(express.json());
  app.use('/api/quest', createQuestRoutes({
    service,
    authenticate: (req, _res, next) => { req.user = { _id: 'user-1' }; next(); },
  }));
  app.use(errorHandler);
  return app;
};

test('GET /today trả nhiệm vụ của người đang đăng nhập', async () => {
  const calls = [];
  const app = buildApp({ today: async (args) => { calls.push(args); return VIEW; } });

  const response = await request(app).get('/api/quest/today');

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { data: VIEW });
  assert.deepEqual(calls, [{ userId: 'user-1' }]);
});

test('POST /today/claim nhận thưởng, kể cả khi không gửi body', async () => {
  const claimed = { ...VIEW, claimed: true, xp_awarded: 20 };
  const app = buildApp({ claim: async () => claimed });

  const response = await request(app).post('/api/quest/today/claim');

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { data: claimed });
});

test('POST /today/claim chặn 400 khi client gửi kèm số XP hay ngày', async () => {
  let called = false;
  const app = buildApp({ claim: async () => { called = true; } });

  const response = await request(app).post('/api/quest/today/claim').send({ xp: 9999, day: '2026-01-01' });

  assert.equal(response.status, 400);
  assert.equal(called, false);
});

test('POST /today/claim trả 409 khi còn nhiệm vụ chưa xong', async () => {
  const app = buildApp({
    claim: async () => { throw ApiError.conflict('Hôm nay còn nhiệm vụ chưa xong.', { code: 'QUESTS_NOT_COMPLETED' }); },
  });

  const response = await request(app).post('/api/quest/today/claim');

  assert.equal(response.status, 409);
  assert.equal(response.body.code, 'QUESTS_NOT_COMPLETED');
});
