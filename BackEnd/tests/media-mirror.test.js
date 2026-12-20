import assert from 'node:assert/strict';
import test from 'node:test';
import express from 'express';
import request from 'supertest';

import { errorHandler, notFoundHandler } from '../src/middleware/error.middleware.js';
import { createMediaMirror } from '../src/shared/files/media-mirror.js';

const SIGNED = 'https://cdn.example.test/clip.mp4?Signature=abc';
const signed = () => new Response(null, { status: 302, headers: { location: SIGNED } });

const appWith = (respond, options = {}) => {
  const calls = [];
  const mirror = createMediaMirror({
    repo: 'ai-do/mixi-media',
    token: 'hf_bi_mat',
    fetchImpl: async (url, init) => {
      calls.push({ url, init });
      return respond();
    },
    ...options,
  });
  const app = express();
  app.use('/uploads', mirror('uploads'));
  app.use(notFoundHandler);
  app.use(errorHandler);
  return { app, calls };
};

test('chuyển hướng tới link ký sẵn, token chỉ gửi cho Hugging Face', async () => {
  const { app, calls } = appWith(signed);
  const response = await request(app).get('/uploads/lesson-videos/n3-01/scene-1.mp4').redirects(0);

  assert.equal(response.status, 302);
  assert.equal(response.headers.location, SIGNED);
  assert.equal(calls[0].url, 'https://huggingface.co/datasets/ai-do/mixi-media/resolve/main/uploads/lesson-videos/n3-01/scene-1.mp4');
  assert.equal(calls[0].init.headers.Authorization, 'Bearer hf_bi_mat');
  assert.equal(JSON.stringify([response.headers, response.text]).includes('hf_bi_mat'), false);
});

test('tên tệp có ngoặc vuông được mã hoá đúng một lần', async () => {
  const { app, calls } = appWith(signed);
  await request(app).get('/uploads/X_%5B00-01%5D_a.mp3').redirects(0);
  assert.ok(calls[0].url.endsWith('/uploads/X_%5B00-01%5D_a.mp3'));
});

test('link được nhớ lại, hết hạn thì hỏi lại', async () => {
  let time = 0;
  const { app, calls } = appWith(signed, { now: () => time });
  await request(app).get('/uploads/a.mp4').redirects(0);
  await request(app).get('/uploads/a.mp4').redirects(0);
  assert.equal(calls.length, 1);
  time = 11 * 60 * 1000;
  await request(app).get('/uploads/a.mp4').redirects(0);
  assert.equal(calls.length, 2);
});

test('tệp không có trong kho là 404 như thường', async () => {
  const { app } = appWith(() => new Response(null, { status: 404 }));
  const response = await request(app).get('/uploads/khong-co.mp4');
  assert.equal(response.status, 404);
  assert.deepEqual(response.body, { message: 'API không tồn tại' });
});

test('ba yêu cầu đồng thời cùng tệp chỉ tra kho một lần và có thể thử lại sau lỗi', async (t) => {
  t.mock.method(console, 'error', () => {});
  let resolve;
  const first = new Promise((done) => { resolve = done; });
  let calls = 0;
  const serve = createMediaMirror({
    fetchImpl: () => (++calls === 1 ? first : signed()),
  })('uploads');
  const serveClip = (method) => serve(
    { method, path: '/clip.mp4' },
    { setHeader() {}, redirect: (_, url) => url },
    (error) => error,
  );
  const requests = ['HEAD', 'GET', 'GET'].map(serveClip);
  resolve(new Response(null, { status: 503 }));
  for (const result of await Promise.all(requests)) assert.ok(result instanceof Error);
  assert.equal(calls, 1);
  assert.equal(await serveClip('GET'), SIGNED);
  assert.equal(calls, 2);
});

test('không cho trèo ra khỏi thư mục của kho', async () => {
  const { app, calls } = appWith(signed);
  for (const path of ['/uploads/%2e%2e%2fbi-mat.mp4', '/uploads/a%5c..%5cb.mp4', '/uploads/%zz']) {
    const response = await request(app).get(path).redirects(0);
    assert.notEqual(response.status, 302, path);
  }
  assert.equal(calls.length, 0);
});

test('token sai hoặc mạng hỏng trả 502, không lộ chi tiết', async (t) => {
  t.mock.method(console, 'error', () => {});
  const broken = [
    () => new Response(null, { status: 401 }),
    () => new Response(null, { status: 307, headers: { location: '/api/resolve-cache/x' } }),
    () => { throw new Error('ECONNRESET'); },
  ];
  for (const respond of broken) {
    const { app } = appWith(respond);
    const response = await request(app).get('/uploads/a.mp4').redirects(0);
    assert.equal(response.status, 502);
    assert.equal(response.body.message, 'Chưa tải được tệp âm thanh hoặc video. Thử lại sau.');
  }
});
