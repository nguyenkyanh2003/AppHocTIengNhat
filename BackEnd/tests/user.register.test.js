import assert from 'node:assert/strict';
import test from 'node:test';

import express from 'express';
import request from 'supertest';

import { errorHandler } from '../src/middleware/error.middleware.js';
import { createUserRoutes } from '../src/modules/users/user.routes.js';
import {
  PASSWORD_MIN_LENGTH, changePasswordBody, loginBody, registerBody, resetPasswordBody,
} from '../src/modules/users/user.schema.js';

const VALID = { username: 'an', hoTen: 'Nguyễn An', email: 'an@example.com', password: '12345678' };

/** Router thật; mọi ca ở đây bị chặn ở schema nên không chạm tới MongoDB. */
const buildApp = () => {
  const app = express();
  app.use(express.json());
  app.use('/api/users', createUserRoutes({
    authService: {},
    authenticate: (_req, _res, next) => next(),
    authorizeAdmin: (_req, _res, next) => next(),
    uploadAvatar: (_req, _res, next) => next(),
  }));
  app.use(errorHandler);
  return app;
};

test('một ngưỡng mật khẩu chung cho đăng ký, đặt lại và đổi mật khẩu: 8 ký tự', () => {
  assert.equal(PASSWORD_MIN_LENGTH, 8);
  assert.equal(registerBody.safeParse({ ...VALID, password: '1234567' }).success, false);
  assert.equal(registerBody.safeParse({ ...VALID, password: '12345678' }).success, true);
});

test('đăng ký: mật khẩu dưới 8 ký tự bị chặn 400 với đúng thông điệp', async () => {
  const response = await request(buildApp()).post('/api/users/register').send({ ...VALID, password: '1234567' });

  assert.equal(response.status, 400);
  assert.equal(response.body.code, 'VALIDATION_ERROR');
  assert.deepEqual(response.body.details, [{ path: 'password', message: 'Mật khẩu phải có ít nhất 8 ký tự.' }]);
});

test('đăng ký: thiếu trường, email sai, hoặc giá trị dạng object/mảng bị chặn trước khi truy vấn', async () => {
  const app = buildApp();

  for (const body of [
    { ...VALID, hoTen: '   ' },
    { ...VALID, email: 'khong-phai-email' },
    { ...VALID, username: { $ne: null } },
    { ...VALID, email: ['an@example.com', 'b@example.com'] },
    { ...VALID, password: 12345678 },
    { ...VALID, trinhDo: 'N6' },
  ]) {
    const response = await request(app).post('/api/users/register').send(body);
    assert.equal(response.status, 400, JSON.stringify(body));
  }
});

test('đăng ký: cắt khoảng trắng, email về chữ thường, mật khẩu giữ nguyên', () => {
  const parsed = registerBody.parse({
    username: '  an  ', hoTen: ' Nguyễn An ', email: '  An@Example.COM ', password: ' pass word ', trinhDo: 'N4',
  });

  assert.deepEqual(parsed, {
    username: 'an', hoTen: 'Nguyễn An', email: 'an@example.com', password: ' pass word ', trinhDo: 'N4',
  });
});

test('đăng ký: tên đăng nhập chỉ nhận chữ không dấu, số, dấu chấm và gạch dưới', async () => {
  for (const username of ['an', 'An.Nguyen_98', 'demo_hocvien']) {
    assert.equal(registerBody.safeParse({ ...VALID, username }).success, true, username);
  }
  for (const username of ['kỳanh', 'đạt', 'ky anh', 'ky-anh', 'さくら', 'ky\u0301']) {
    const response = await request(buildApp()).post('/api/users/register').send({ ...VALID, username });
    assert.equal(response.status, 400, username);
    assert.deepEqual(response.body.details, [{
      path: 'username', message: 'Tên đăng nhập chỉ dùng chữ không dấu, số, dấu chấm và gạch dưới.',
    }]);
  }
  // Để trống chỉ báo một lỗi, không kèm câu về ký tự.
  assert.equal(registerBody.safeParse({ ...VALID, username: ' ' }).error.issues.length, 1);
});

test('mật khẩu mới có dấu bị chặn ở cả đăng ký, đặt lại và đổi mật khẩu', () => {
  for (const password of ['mậtkhẩu1', 'đdddddddd', 'matkhau\u0301']) {
    for (const result of [
      registerBody.safeParse({ ...VALID, password }),
      resetPasswordBody.safeParse({ token: 't', newPassword: password }),
      changePasswordBody.safeParse({ newPassword: password }),
    ]) {
      assert.deepEqual(result.error?.issues.map((issue) => issue.message), ['Mật khẩu đang có dấu, hãy tắt bộ gõ tiếng Việt.']);
    }
  }
  assert.equal(registerBody.safeParse({ ...VALID, password: 'M@t-kh4u ~!#$%^' }).success, true);
});

test('đăng nhập và mật khẩu hiện tại không kiểm dấu: tài khoản cũ lỡ có dấu vẫn vào được', () => {
  assert.equal(loginBody.safeParse({ username: 'kỳanh', password: 'mậtkhẩu' }).success, true);
  assert.equal(changePasswordBody.safeParse({ oldPassword: 'mậtkhẩu', newPassword: 'matkhaumoi' }).success, true);
});
