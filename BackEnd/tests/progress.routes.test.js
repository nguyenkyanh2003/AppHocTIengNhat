import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler, notFoundHandler } from '../src/middleware/error.middleware.js';
import { createProgressRoutes } from '../src/modules/progress/progress.routes.js';

const asUser = (req, _res, next) => {
  req.user = { _id: 'user-1' };
  next();
};

const denyAdmin = (_req, res) => res.status(403).json({ message: 'Chỉ admin.' });

const recordingService = (overrides = {}) => {
  const calls = [];
  const record = (name, result) => async (...args) => {
    calls.push([name, ...args]);
    return result;
  };
  return {
    calls,
    listLessonProgress: record('listLessonProgress', []),
    dashboardStats: record('dashboardStats', { vocabulary_learned: 0 }),
    timeline: record('timeline', []),
    heatmap: record('heatmap', []),
    breakdown: record('breakdown', { lessons_by_level: [], exercises_by_type: [] }),
    adminAnalytics: record('adminAnalytics', { period: '7d' }),
    ...overrides,
  };
};

/** App tối thiểu: router thật + service giả + auth giả, không cần MongoDB. */
const buildApp = (service, { authenticateAsAdmin = asUser } = {}) => {
  const app = express();
  app.use(express.json());
  app.use('/api/progress', createProgressRoutes({ service, authenticate: asUser, authenticateAsAdmin }));
  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
};

test('GET /progress trả { data, total }; chưa học bài nào vẫn là 200 với mảng rỗng', async () => {
  const service = recordingService();

  const empty = await request(buildApp(service)).get('/api/progress');

  assert.equal(empty.status, 200);
  assert.deepEqual(empty.body, { data: [], total: 0 });
  assert.deepEqual(service.calls, [['listLessonProgress', 'user-1']]);
});

test('GET /progress đổi mốc thời gian sang giờ Việt Nam như các màn tiến độ khác', async () => {
  const service = recordingService({
    listLessonProgress: async () => [
      { _id: 'p1', last_studied_at: new Date('2026-11-03T18:30:00.000Z'), completed_at: null },
    ],
  });

  const response = await request(buildApp(service)).get('/api/progress');

  assert.equal(response.body.total, 1);
  assert.equal(response.body.data[0].last_studied_at, '2026-11-04 01:30:00');
});

test('dashboard: số liệu là { data }, chuỗi ngày là { data, total }', async () => {
  const stats = { vocabulary_learned: 12, kanji_learned: 5 };
  const timeline = [{ date: '2026-11-04', exercises: 1, lessons: 0, time: 60, xp: 10 }];
  const heatmap = [{ date: '2026-11-04', count: 2, time: 60 }];
  const breakdown = { lessons_by_level: [{ _id: 'N5' }], exercises_by_type: [] };
  const app = buildApp(
    recordingService({
      dashboardStats: async () => stats,
      timeline: async () => timeline,
      heatmap: async () => heatmap,
      breakdown: async () => breakdown,
    }),
  );

  assert.deepEqual((await request(app).get('/api/progress/dashboard/stats')).body, { data: stats });
  assert.deepEqual((await request(app).get('/api/progress/dashboard/timeline')).body, { data: timeline, total: 1 });
  assert.deepEqual((await request(app).get('/api/progress/dashboard/heatmap')).body, { data: heatmap, total: 1 });
  assert.deepEqual((await request(app).get('/api/progress/dashboard/breakdown')).body, { data: breakdown });
});

test('timeline mặc định một tuần và chặn kỳ lạ trước khi tới service', async () => {
  const service = recordingService();
  const app = buildApp(service);

  await request(app).get('/api/progress/dashboard/timeline');
  await request(app).get('/api/progress/dashboard/timeline?period=year');
  const bad = await request(app).get('/api/progress/dashboard/timeline?period=decade');

  assert.equal(bad.status, 400);
  assert.equal(bad.body.code, 'VALIDATION_ERROR');
  assert.deepEqual(service.calls, [
    ['timeline', 'user-1', 'week'],
    ['timeline', 'user-1', 'year'],
  ]);
});

test('heatmap nhận năm dạng số, bỏ trống thì để service chọn năm hiện tại', async () => {
  const service = recordingService();
  const app = buildApp(service);

  await request(app).get('/api/progress/dashboard/heatmap');
  await request(app).get('/api/progress/dashboard/heatmap?year=2025');
  const bad = await request(app).get('/api/progress/dashboard/heatmap?year=abc');

  assert.equal(bad.status, 400);
  assert.deepEqual(service.calls, [
    ['heatmap', 'user-1', undefined],
    ['heatmap', 'user-1', 2025],
  ]);
});

test('analytics admin mặc định 7 ngày, chặn kỳ lạ, và đi qua auth admin', async () => {
  const service = recordingService();
  const app = buildApp(service);

  assert.deepEqual((await request(app).get('/api/progress/admin/analytics')).body, { data: { period: '7d' } });
  await request(app).get('/api/progress/admin/analytics?period=90d');
  assert.equal((await request(app).get('/api/progress/admin/analytics?period=1y')).status, 400);
  assert.deepEqual(service.calls, [
    ['adminAnalytics', '7d'],
    ['adminAnalytics', '90d'],
  ]);

  const denied = await request(buildApp(service, { authenticateAsAdmin: denyAdmin })).get(
    '/api/progress/admin/analytics',
  );
  assert.equal(denied.status, 403);
});

test('GET /progress/home/today trả phần "hôm nay học gì" của Trang chủ trong một lần gọi', async () => {
  const calls = [];
  const view = { lesson_level: 'N5', lesson_progress: [], lessons: [], word_of_day: null };
  const homeToday = { today: async (args) => { calls.push(args); return view; } };
  const app = express();
  app.use('/api/progress', createProgressRoutes({ service: recordingService(), homeToday, authenticate: asUser }));
  app.use(errorHandler);

  const response = await request(app).get('/api/progress/home/today?level=N4&word_level=N5&day=1075');

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { data: view });
  assert.deepEqual(calls, [{ userId: 'user-1', level: 'N4', wordLevel: 'N5', day: 1075 }]);
});

test('GET /progress/home/today chặn 400 khi thiếu trình độ hay ngày, không gọi service', async () => {
  let called = false;
  const homeToday = { today: async () => { called = true; } };
  const app = express();
  app.use('/api/progress', createProgressRoutes({ service: recordingService(), homeToday, authenticate: asUser }));
  app.use(errorHandler);

  for (const query of ['level=N5&word_level=N5', 'level=N9&word_level=N5&day=1', 'level=N5&word_level=N5&day=-1']) {
    const response = await request(app).get(`/api/progress/home/today?${query}`);
    assert.equal(response.status, 400, query);
  }
  assert.equal(called, false);
});
