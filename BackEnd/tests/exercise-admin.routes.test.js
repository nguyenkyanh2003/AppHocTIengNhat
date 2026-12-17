import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler, notFoundHandler } from '../src/middleware/error.middleware.js';
import { createExerciseRoutes } from '../src/modules/exercise/exercise.routes.js';

const ID = '507f1f77bcf86cd799439011';
const QUESTION = '507f1f77bcf86cd799439033';
const ADMIN = '/api/exercise/admin';
const question = {
  content: '「本」 nghĩa là gì?',
  answers: [{ content: 'sách', is_correct: true }, { content: 'bút', is_correct: false }],
};
const body = { lesson_id: ID, title: ' Ôn bài 1 ', type: 'Từ vựng', level: 'N5', questions: [question] };

const buildApp = ({ isAdmin = true } = {}) => {
  const calls = [];
  const record = (name, result) => async (...args) => { calls.push([name, ...args]); return result; };
  const app = express();
  app.use(express.json());
  app.use('/api/exercise', createExerciseRoutes({
    service: { detail: record('người học') },
    submission: {},
    admin: {
      list: record('list', { items: [{ _id: ID }], total: 1, page: 1, limit: 20 }),
      detail: record('detail', { _id: ID, questions: [question] }),
      create: record('create', { _id: ID }),
      update: record('update', { _id: ID }),
      remove: record('remove'),
    },
    authenticate: (_req, _res, next) => next(),
    authorizeAdmin: (_req, res, next) => (isAdmin ? next() : res.status(403).json({ message: 'Chỉ admin.' })),
  }));
  app.use(notFoundHandler);
  app.use(errorHandler);
  return { app, calls };
};

test('danh sách theo contract phân trang; bộ lọc trống bị bỏ, bộ lọc lạ là 400', async () => {
  const { app, calls } = buildApp();

  const response = await request(app).get(`${ADMIN}/all`).query({ level: 'N5', type: '', status: 'hidden', search: 'bài' });
  assert.deepEqual(response.body, { data: [{ _id: ID }], page: 1, limit: 20, total: 1, totalPages: 1 });
  assert.deepEqual(calls, [['list', { page: 1, limit: 20, level: 'N5', type: undefined, status: 'hidden', search: 'bài' }]]);

  for (const query of [{ level: 'N6' }, { type: 'Nghe' }, { status: 'deleted' }, { lesson: 'abc' }]) {
    assert.equal((await request(app).get(`${ADMIN}/all`).query(query)).status, 400, JSON.stringify(query));
  }
});

test('thêm bài: 201, điền mặc định; `/admin/*` không rơi vào route chi tiết của người học', async () => {
  const { app, calls } = buildApp();

  const response = await request(app).post(ADMIN).send(body);
  assert.equal(response.status, 201);
  assert.deepEqual(calls[0], ['create', { ...body, title: 'Ôn bài 1', time_limit: 0, pass_score: 60, is_active: true }]);

  await request(app).get(`${ADMIN}/${ID}`);
  assert.deepEqual(calls.at(-1), ['detail', ID]);
});

test('câu hỏi phải có 2–4 đáp án khác nhau và đúng một đáp án đúng', async () => {
  const { app, calls } = buildApp();
  const [right, wrong] = question.answers;
  const withAnswers = (answers) => ({ ...body, questions: [{ ...question, answers }] });
  const extra = ['a', 'b', 'c', 'd'].map((content) => ({ content, is_correct: false }));

  for (const [reason, invalid] of Object.entries({
    'không có câu nào': { ...body, questions: [] },
    'một đáp án': withAnswers([right]),
    'năm đáp án': withAnswers([right, ...extra]),
    'không đáp án đúng': withAnswers([wrong, { ...wrong, content: 'vở' }]),
    'hai đáp án đúng': withAnswers([right, { ...right, content: 'vở' }]),
    'hai đáp án giống nhau': withAnswers([right, { ...right, is_correct: false }]),
    'thiếu bài học': { ...body, lesson_id: '' },
    'điểm đạt quá 100': { ...body, pass_score: 101 },
  })) {
    assert.equal((await request(app).post(ADMIN).send(invalid)).status, 400, reason);
  }
  assert.deepEqual(calls, []);
});

test('sửa giữ `_id` câu hỏi gửi lên và không tự chèn mặc định; body rỗng 400', async () => {
  const { app, calls } = buildApp();
  const questions = [{ _id: QUESTION, ...question }];

  await request(app).put(`${ADMIN}/${ID}`).send({ questions });
  assert.deepEqual(calls, [['update', ID, { questions }]]);

  assert.equal((await request(app).put(`${ADMIN}/${ID}`).send({})).status, 400);
  assert.deepEqual((await request(app).delete(`${ADMIN}/${ID}`)).body.data, { deleted: true });
});

test('người học không chạm được route quản trị nào', async () => {
  const { app, calls } = buildApp({ isAdmin: false });

  const responses = await Promise.all([
    request(app).get(`${ADMIN}/all`),
    request(app).get(`${ADMIN}/${ID}`),
    request(app).post(ADMIN).send(body),
    request(app).put(`${ADMIN}/${ID}`).send(body),
    request(app).delete(`${ADMIN}/${ID}`),
  ]);

  assert.deepEqual(responses.map(({ status }) => status), [403, 403, 403, 403, 403]);
  assert.deepEqual(calls, []);
});
