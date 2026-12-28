import assert from 'node:assert/strict';
import test from 'node:test';

import { parseMysql } from '../src/config/env.js';

const base = { MYSQL_HOST: 'db.example.com', MYSQL_USER: 'mixi', MYSQL_DATABASE: 'mixi' };

test('máy chủ ở xa mặc định phải mã hoá, máy cục bộ thì không', () => {
  assert.equal(parseMysql(base).ssl, true);
  assert.equal(parseMysql({ ...base, MYSQL_HOST: '127.0.0.1' }).ssl, false);
  assert.equal(parseMysql({ ...base, MYSQL_HOST: 'mysql', MYSQL_SSL: 'false' }).ssl, false);
});

test('cổng mặc định là 3306, mật khẩu trống được giữ là chuỗi rỗng', () => {
  assert.deepEqual(parseMysql({ ...base, MYSQL_PORT: '4000', MYSQL_PASSWORD: 'x' }),
    { host: 'db.example.com', port: 4000, user: 'mixi', password: 'x', database: 'mixi', ssl: true });
  assert.equal(parseMysql(base).port, 3306);
  assert.equal(parseMysql(base).password, '');
});
