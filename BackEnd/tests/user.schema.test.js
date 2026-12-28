import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { updateProfileBody } from '../src/modules/users/user.schema.js';

/** Máy chủ có thể chạy theo giờ UTC (Render) hoặc giờ Việt Nam (máy cá nhân). */
const original = process.env.TZ;
before(() => {
  process.env.TZ = 'Asia/Ho_Chi_Minh';
});
after(() => {
  if (original === undefined) delete process.env.TZ;
  else process.env.TZ = original;
});

const birthDate = (ngaySinh) => updateProfileBody.parse({ ngaySinh }).ngaySinh;

test('ngày sinh giữ đúng ngày người dùng chọn, dù máy chủ ở múi giờ nào', () => {
  assert.equal(new Date('2000-05-06T00:00:00').getTimezoneOffset(), -420);
  assert.equal(birthDate('2000-05-06T00:00:00.000').toISOString(), '2000-05-06T00:00:00.000Z');
  assert.equal(birthDate('2000-05-06').toISOString(), '2000-05-06T00:00:00.000Z');
});

test('ngày sinh không có thật hoặc không phải ngày thì bị từ chối', () => {
  for (const value of ['2000-02-31', '06/05/2000', '', 'abc', null, 5]) {
    assert.equal(updateProfileBody.safeParse({ ngaySinh: value }).success, false, String(value));
  }
});
