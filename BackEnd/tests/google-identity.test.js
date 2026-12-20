import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import test from 'node:test';

import { OAuth2Client } from 'google-auth-library';
import jwt from 'jsonwebtoken';

import { createGoogleIdentity } from '../src/modules/users/google-identity.js';
import { pickUsername, usernameBase } from '../src/modules/users/google-username.js';

const CLIENT_ID = 'mixi.apps.googleusercontent.com';
const keys = () =>
  generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  });
const GOOGLE = keys();

const CLAIMS = { sub: 'g-1', email: 'Lan@Example.com', email_verified: true, name: ' Nguyễn Lan ' };

const sign = (claims = {}, { key = GOOGLE.privateKey, audience = CLIENT_ID, issuer = 'https://accounts.google.com', ...options } = {}) =>
  jwt.sign({ ...CLAIMS, ...claims }, key, { algorithm: 'RS256', keyid: 'k1', expiresIn: '1h', audience, issuer, ...options });

/** Thư viện thật của Google, chỉ thay bước tải khoá công khai để không ra mạng. */
const identity = ({ clientId = CLIENT_ID, certs = async () => ({ certs: { k1: GOOGLE.publicKey } }) } = {}) => {
  const client = new OAuth2Client();
  client.getFederatedSignonCertsAsync = certs;
  return createGoogleIdentity({ clientId, client });
};

const rejectsWith = (status, code) => (error) => {
  assert.equal(error.status, status);
  assert.equal(error.code, code);
  return true;
};

test('token đúng: trả mã Google, email chữ thường và họ tên', async () => {
  assert.deepEqual(await identity().verify(sign()), { googleId: 'g-1', email: 'lan@example.com', name: 'Nguyễn Lan' });
  assert.equal((await identity().verify(sign({ name: undefined }))).name, '');
});

test('token của ứng dụng khác, ký giả, hết hạn, sai nơi cấp hay email chưa xác minh đều bị từ chối', async () => {
  const hour = 60 * 60;
  const past = Math.floor(Date.now() / 1000) - 3 * hour;
  const bad = {
    'ứng dụng khác': sign({}, { audience: 'ung-dung-khac.apps.googleusercontent.com' }),
    'ký bằng khoá lạ': sign({}, { key: keys().privateKey }),
    'hết hạn': sign({ iat: past }, { expiresIn: hour }),
    'sai nơi cấp': sign({}, { issuer: 'https://evil.example.com' }),
    'không ký': jwt.sign(CLAIMS, null, { algorithm: 'none', audience: CLIENT_ID, issuer: 'accounts.google.com', expiresIn: '1h' }),
    'email chưa xác minh': sign({ email_verified: false }),
    'thiếu email': sign({ email: undefined }),
    'không phải JWT': 'abc',
  };
  for (const [reason, token] of Object.entries(bad)) {
    await assert.rejects(identity().verify(token), rejectsWith(401, 'INVALID_GOOGLE_TOKEN'), reason);
  }
});

test('chưa cấu hình client ID, hay không tải được khoá của Google, là lỗi máy chủ chứ không phải token sai', async (t) => {
  t.mock.method(console, 'error', () => {});
  await assert.rejects(createGoogleIdentity({ clientId: '' }).verify(sign()), rejectsWith(503, 'GOOGLE_NOT_CONFIGURED'));

  const offline = identity({ certs: async () => { throw new Error('mất mạng'); } });
  await assert.rejects(offline.verify(sign()), rejectsWith(503, 'GOOGLE_UNAVAILABLE'));
});

test('tên đăng nhập lấy từ họ tên bỏ dấu; tên không có chữ Latinh dùng tên chung', () => {
  assert.equal(usernameBase('Đỗ Thị Ánh Nguyệt'), 'dothianhnguyet');
  assert.equal(usernameBase('山田太郎'), 'hocvien');
  assert.equal(usernameBase('Li'), 'hocvien');
  assert.equal(usernameBase(''), 'hocvien');
  assert.ok(usernameBase('a'.repeat(60)).length <= 20);
  for (const name of ['Đỗ Thị Ánh Nguyệt', "O'Neil, Jr.", '山田']) assert.match(usernameBase(name), /^[A-Za-z0-9._]{3,}$/);
});

test('trùng tên thì thêm số cho tới khi còn trống', async () => {
  const taken = new Set(['lannguyen', 'lannguyen1111']);
  const numbers = [1111, 2222];
  const picked = await pickUsername({ name: 'Lan Nguyễn', isTaken: async (name) => taken.has(name), random: () => numbers.shift() });
  assert.equal(picked, 'lannguyen2222');
});
