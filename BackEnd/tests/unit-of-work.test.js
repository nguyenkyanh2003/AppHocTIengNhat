import assert from 'node:assert/strict';
import test from 'node:test';

import { createUnitOfWork, RetryTransaction } from '../src/shared/db/unit-of-work.js';

const fake = () => {
  const events = [];
  const session = {
    commit: async () => { events.push('commit'); },
    rollback: async () => { events.push('rollback'); },
  };
  return { events, session, begin: async () => { events.push('begin'); return session; }, backoff: async () => {} };
};
const mysqlError = (errno) => Object.assign(new Error(`errno ${errno}`), { errno });
const DEADLOCK = 1213;

test('giao dịch truyền session, chốt và trả giá trị', async () => {
  const db = fake();
  const value = await createUnitOfWork(db).run(async ({ session }) => {
    assert.equal(session, db.session);
    return 42;
  });
  assert.equal(value, 42);
  assert.deepEqual(db.events, ['begin', 'commit']);
});

test('lỗi nghiệp vụ thì huỷ, không chạy lại, không chờ', async () => {
  const db = fake();
  const waits = [];
  const run = createUnitOfWork({ ...db, backoff: async (attempt) => waits.push(attempt) })
    .run(async () => { throw new Error('business'); });
  await assert.rejects(run, /business/);
  assert.deepEqual(db.events, ['begin', 'rollback']);
  assert.deepEqual(waits, []);
});

for (const [name, error] of [
  ['deadlock', mysqlError(DEADLOCK)],
  ['chờ khoá quá lâu', mysqlError(1205)],
  ['xung đột ghi của TiDB', mysqlError(9007)],
  ['repository xin chạy lại', new RetryTransaction('trùng khoá')],
]) {
  test(`${name}: chạy lại cả giao dịch, chờ dài dần`, async () => {
    const db = fake();
    const waits = [];
    let calls = 0;
    await createUnitOfWork({ ...db, backoff: async (attempt) => waits.push(attempt) }).run(async () => {
      calls += 1;
      if (calls < 3) throw error;
    });
    assert.deepEqual(waits, [1, 2]);
    assert.deepEqual(db.events, ['begin', 'rollback', 'begin', 'rollback', 'begin', 'commit']);
  });
}

test('số lần chạy lại có giới hạn', async () => {
  let calls = 0;
  const run = createUnitOfWork({ ...fake(), maxRetries: 3 }).run(async () => { calls += 1; throw mysqlError(DEADLOCK); });
  await assert.rejects(run, /1213/);
  assert.equal(calls, 3);
});

test('deadlock lúc COMMIT: chưa ghi gì nên chạy lại từ đầu', async () => {
  const db = fake();
  let commits = 0;
  let calls = 0;
  db.session.commit = async () => { commits += 1; if (commits === 1) throw mysqlError(DEADLOCK); };
  await createUnitOfWork(db).run(async () => { calls += 1; });
  assert.equal(calls, 2);
});

test('mất kết nối lúc COMMIT: không biết đã ghi hay chưa nên không chạy lại', async () => {
  const db = fake();
  let calls = 0;
  db.session.commit = async () => { throw Object.assign(new Error('mất kết nối'), { code: 'PROTOCOL_CONNECTION_LOST' }); };
  await assert.rejects(createUnitOfWork(db).run(async () => { calls += 1; }), /mất kết nối/);
  assert.equal(calls, 1);
});

test('lệnh huỷ hỏng không che mất lỗi gốc', async () => {
  const db = fake();
  db.session.rollback = async () => { throw new Error('connection lost'); };
  await assert.rejects(createUnitOfWork(db).run(async () => { throw new Error('business'); }), /business/);
});
