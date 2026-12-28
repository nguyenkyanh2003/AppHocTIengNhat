import assert from 'node:assert/strict';
import test from 'node:test';

import { isDuplicateKeyError } from '../src/shared/db/duplicate-key.js';

const duplicateKey = () => Object.assign(new Error('Duplicate entry'), { errno: 1062 });

// --- nhận diện lỗi trùng -----------------------------------------------------

test('isDuplicateKeyError nhận đúng mã 1062 của MySQL, và hỏi được đúng một khoá', () => {
  assert.equal(isDuplicateKeyError(duplicateKey()), true);
  const email = Object.assign(new Error('x'), { errno: 1062, sqlMessage: "Duplicate entry 'a' for key 'users.uq_users_email'" });
  assert.equal(isDuplicateKeyError(email, 'uq_users_email'), true);
  assert.equal(isDuplicateKeyError(email, 'uq_users_username'), false);
  assert.equal(isDuplicateKeyError(new Error('mất kết nối')), false);
  assert.equal(isDuplicateKeyError(undefined), false);
});
