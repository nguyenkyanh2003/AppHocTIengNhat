import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';

import mongoose from 'mongoose';

import {
  KEPT_REFERENCES,
  PERSONAL_DATA,
  createAccountDataRepository,
} from '../src/modules/users/account-data.repository.js';

const USER_ID = '64b7f0c2a1b2c3d4e5f60700';

/** Mọi trường `ref: 'User'` của mọi model, dạng `Model.trường` (kể cả trong mảng con). */
const userReferences = async () => {
  const modelDir = new URL('../model/', import.meta.url);
  for (const file of fs.readdirSync(modelDir).filter((name) => name.endsWith('.js'))) {
    await import(new URL(file, modelDir));
  }
  const found = [];
  const walk = (modelName, schema, prefix = '') => {
    schema.eachPath((path, type) => {
      const ref = type.options?.ref ?? type.caster?.options?.ref;
      if (ref === 'User') found.push(`${modelName}.${prefix}${path}`);
      if (type.schema) walk(modelName, type.schema, `${prefix}${path}.`);
    });
  };
  for (const name of mongoose.modelNames()) walk(name, mongoose.model(name).schema);
  return found.sort();
};

test('mọi trường trỏ tới người dùng đều được xoá theo tài khoản, hoặc được giữ có chủ đích', async () => {
  const erased = PERSONAL_DATA.map(([model, field]) => `${model.modelName}.${field}`);
  const covered = [...erased, ...KEPT_REFERENCES].sort();

  assert.deepEqual(
    await userReferences(),
    covered,
    'model mới có dữ liệu cá nhân thì thêm vào PERSONAL_DATA; trường không còn thì gỡ khỏi danh sách',
  );
});

/** Model giả ghi lại từng lệnh ghi cùng session của nó. */
const recorder = () => {
  const log = [];
  const model = (name) => ({
    async deleteMany(filter, { session }) {
      log.push([name, 'deleteMany', filter, session]);
    },
    async updateMany(filter, update, { session }) {
      log.push([name, 'updateMany', filter, update, session]);
    },
  });
  const users = (profile) => ({
    findByIdAndDelete: (id, { session }) => ({
      select: (fields) => ({
        lean: async () => {
          log.push(['User', 'findByIdAndDelete', id, session, fields]);
          return profile;
        },
      }),
    }),
  });
  /** Collection cũ không còn model: ghi id dạng chuỗi cho dễ so. */
  const connection = {
    collection: (name) => ({
      async deleteMany(filter, { session }) {
        log.push([name, 'deleteMany', String(filter.user_id), session]);
      },
      async updateMany(filter, update, { session }) {
        log.push([name, 'updateMany', String(filter['members.user_id']), String(update.$pull.members.user_id), session]);
      },
    }),
  };
  return { log, model, users, connection };
};

test('xoá tài khoản: xoá hồ sơ, mọi dữ liệu cá nhân, bỏ tên người gửi, dọn nhóm học cũ — cùng một session', async () => {
  const { log, model, users, connection } = recorder();
  const repository = createAccountDataRepository({
    User: users({ _id: USER_ID, AnhDaiDien: '/uploads/avatars/an.png' }),
    personalData: [[model('SRSProgress'), 'user'], [model('Report'), 'user_id']],
    Notification: model('Notification'),
    connection,
  });

  const removed = await repository.eraseAccount({ userId: USER_ID, session: 'tx' });

  assert.deepEqual(removed, { _id: USER_ID, AnhDaiDien: '/uploads/avatars/an.png' });
  assert.deepEqual(log, [
    ['User', 'findByIdAndDelete', USER_ID, 'tx', '-MatKhau'],
    ['SRSProgress', 'deleteMany', { user: USER_ID }, 'tx'],
    ['Report', 'deleteMany', { user_id: USER_ID }, 'tx'],
    ['Notification', 'updateMany', { sender: USER_ID }, { $set: { sender: null } }, 'tx'],
    ['groupchats', 'deleteMany', USER_ID, 'tx'],
    ['studygroups', 'updateMany', USER_ID, USER_ID, 'tx'],
  ]);
});

test('xoá tài khoản không còn tồn tại: trả null và không đụng dữ liệu nào khác', async () => {
  const { log, model, users, connection } = recorder();
  const repository = createAccountDataRepository({
    User: users(null),
    personalData: [[model('SRSProgress'), 'user']],
    Notification: model('Notification'),
    connection,
  });

  assert.equal(await repository.eraseAccount({ userId: USER_ID, session: 'tx' }), null);
  assert.deepEqual(log.map(([name, operation]) => `${name}.${operation}`), ['User.findByIdAndDelete']);
});
