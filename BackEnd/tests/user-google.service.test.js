import assert from 'node:assert/strict';
import test from 'node:test';

import User from '../model/User.js';
import { createUserAuthService } from '../src/modules/users/user-auth.service.js';
import { createUserService } from '../src/modules/users/user.service.js';

const NOW = new Date('2026-12-20T00:00:00.000Z');
const LAN = { googleId: 'g-lan', email: 'lan@example.com', name: 'Nguyễn Lan' };

const OLD_ACCOUNT = {
  _id: 'u-cu', TenDangNhap: 'lan_cu', HoTen: 'Lan', Email: LAN.email, MatKhau: 'hashed:mat-khau-cu',
  VaiTro: 'user', TrangThai: 'active', TrinhDo: 'N4', tokenVersion: 0,
};
const GOOGLE_ACCOUNT = { ...OLD_ACCOUNT, _id: 'u-gg', MatKhau: undefined, google_id: LAN.googleId, password_set: false };

const hasher = { hash: async (plain) => `hashed:${plain}`, compare: async (plain, hashed) => hashed === `hashed:${plain}` };

const build = (seed = [], { identity = LAN } = {}) => {
  const store = seed.map((user) => ({ ...user }));
  const sessions = [];
  const find = async (predicate) => {
    const user = store.find(predicate);
    return user ? { ...user } : null;
  };
  const repository = {
    findByGoogleId: (id) => find((user) => user.google_id === id),
    findByEmail: (email) => find((user) => user.Email === email),
    findById: (id) => find((user) => user._id === id),
    usernameTaken: async (name) => store.some((user) => user.TenDangNhap === name),
    linkGoogle: async ({ id, googleId }) => {
      const user = store.find((entry) => entry._id === id && !entry.google_id);
      if (!user) return null;
      user.google_id = googleId;
      return { ...user };
    },
    create: async (doc) => {
      const user = { _id: `u-${store.length + 1}`, TrangThai: 'active', tokenVersion: 0, ...doc };
      store.push(user);
      return { ...user };
    },
    touchLastLogin: ({ id }) => find((user) => user._id === id),
    readStreakSummary: async () => ({ current: 0 }),
  };
  const service = createUserAuthService({
    userRepository: repository,
    sessionRepository: {
      create: async ({ userId }) => {
        sessions.push(userId);
        return { _id: `s-${sessions.length}`, rotation: 0 };
      },
    },
    mailer: {},
    passwordHasher: hasher,
    google: { verify: async () => identity },
    jwtSecret: 'test-secret-at-least-32-characters-long',
    now: () => NOW,
  });
  return { service, store, sessions };
};

const rejectsWith = (status, code) => (error) => {
  assert.equal(error.status, status);
  if (code) assert.equal(error.code, code);
  return true;
};

test('người mới: hỏi trình độ trước, chưa tạo gì; có trình độ thì tạo tài khoản và vào luôn', async () => {
  const { service, store, sessions } = build();

  assert.deepEqual(await service.loginWithGoogle({ idToken: 't' }), { status: 'signup_required', email: LAN.email, name: LAN.name });
  assert.deepEqual([store.length, sessions.length], [0, 0]);

  const result = await service.loginWithGoogle({ idToken: 't', trinhDo: 'N3' });

  assert.equal(result.status, 'signed_in');
  assert.ok(result.token && result.refreshToken);
  assert.deepEqual(
    [result.user.TenDangNhap, result.user.HoTen, result.user.Email, result.user.TrinhDo, result.user.VaiTro],
    ['nguyenlan', 'Nguyễn Lan', LAN.email, 'N3', 'user'],
  );
  assert.equal(result.user.password_set, false);
  assert.ok(!('google_id' in result.user), 'mã Google không trả ra ngoài');
  assert.equal(store[0].google_id, LAN.googleId);
  assert.deepEqual(sessions, [store[0]._id]);
});

test('tài khoản Google không có tên: dùng tên đăng nhập làm họ tên', async () => {
  const { service } = build([], { identity: { ...LAN, name: '' } });
  const { user } = await service.loginWithGoogle({ idToken: 't', trinhDo: 'N5' });
  assert.deepEqual([user.TenDangNhap, user.HoTen], ['hocvien', 'hocvien']);
});

test('lần sau vào thẳng bằng mã Google, kể cả khi email trong ứng dụng đã đổi', async () => {
  const { service, store, sessions } = build([{ ...GOOGLE_ACCOUNT, Email: 'moi@example.com' }]);
  const result = await service.loginWithGoogle({ idToken: 't' });
  assert.equal(result.status, 'signed_in');
  assert.equal(result.user._id, 'u-gg');
  assert.deepEqual([store.length, sessions.length], [1, 1]);
});

test('email trùng tài khoản cũ: không tự nối, hỏi mật khẩu đúng một lần rồi lần sau vào thẳng', async () => {
  const { service, store, sessions } = build([OLD_ACCOUNT]);

  assert.deepEqual(await service.loginWithGoogle({ idToken: 't' }), { status: 'link_required', email: LAN.email });
  // Gửi kèm trình độ cũng không được tạo tài khoản thứ hai cùng email.
  assert.equal((await service.loginWithGoogle({ idToken: 't', trinhDo: 'N1' })).status, 'link_required');
  await assert.rejects(service.loginWithGoogle({ idToken: 't', password: 'doan-bua' }), rejectsWith(401, 'WRONG_PASSWORD'));
  assert.equal(store[0].google_id, undefined);
  assert.equal(sessions.length, 0);

  const linked = await service.loginWithGoogle({ idToken: 't', password: 'mat-khau-cu' });
  assert.equal(linked.user._id, 'u-cu');
  assert.equal(linked.user.password_set, true, 'vẫn đăng nhập bằng mật khẩu được');
  assert.equal(linked.user.TrinhDo, 'N4');
  assert.equal((await service.loginWithGoogle({ idToken: 't' })).status, 'signed_in');
});

test('tài khoản cùng email đã nối với Google khác thì từ chối', async () => {
  const { service } = build([{ ...OLD_ACCOUNT, google_id: 'g-khac' }]);
  await assert.rejects(service.loginWithGoogle({ idToken: 't', password: 'mat-khau-cu' }), rejectsWith(409, 'GOOGLE_ACCOUNT_MISMATCH'));
});

test('tài khoản bị khoá không vào được bằng Google, cũng không nối được', async () => {
  const linked = build([{ ...GOOGLE_ACCOUNT, TrangThai: 'locked' }]);
  await assert.rejects(linked.service.loginWithGoogle({ idToken: 't' }), rejectsWith(403));

  const old = build([{ ...OLD_ACCOUNT, TrangThai: 'banned' }]);
  await assert.rejects(old.service.loginWithGoogle({ idToken: 't', password: 'mat-khau-cu' }), rejectsWith(403));
  assert.equal(old.store[0].google_id, undefined);
  assert.deepEqual([...linked.sessions, ...old.sessions], []);
});

test('tài khoản chỉ có Google tự đổi mật khẩu: nói rõ là chưa có mật khẩu, không lỗi máy chủ', async () => {
  const { service } = build([GOOGLE_ACCOUNT]);
  await assert.rejects(
    service.changePassword({ actor: GOOGLE_ACCOUNT, targetUserId: 'u-gg', oldPassword: 'x', newPassword: 'mat-khau-moi' }),
    rejectsWith(400, 'PASSWORD_NOT_SET'),
  );
});

test('xoá tài khoản chỉ có Google: phải xác nhận bằng đúng tài khoản Google đó', async () => {
  const erased = [];
  const buildDelete = (googleId) =>
    createUserService({
      repository: { findById: async () => ({ ...GOOGLE_ACCOUNT }) },
      accountData: { eraseAccount: async ({ userId }) => { erased.push(userId); return {}; } },
      unitOfWork: { run: (work) => work({ session: 'phien' }) },
      passwordHasher: hasher,
      google: { verify: async () => ({ ...LAN, googleId }) },
      images: { remove: async () => {} },
    });
  const actor = { _id: 'u-gg', VaiTro: 'user' };

  await assert.rejects(buildDelete(LAN.googleId).deleteOwnAccount({ actor, password: 'bat-ky' }), rejectsWith(400, 'GOOGLE_REQUIRED'));
  await assert.rejects(buildDelete('g-khac').deleteOwnAccount({ actor, idToken: 't' }), rejectsWith(403, 'WRONG_GOOGLE_ACCOUNT'));
  assert.deepEqual(erased, []);

  await buildDelete(LAN.googleId).deleteOwnAccount({ actor, idToken: 't' });
  assert.deepEqual(erased, ['u-gg']);
});

test('xác nhận bằng Google không thay được mật khẩu của tài khoản có mật khẩu', async () => {
  const service = createUserService({ repository: { findById: async () => ({ ...OLD_ACCOUNT }) }, passwordHasher: hasher });
  await assert.rejects(service.deleteOwnAccount({ actor: { _id: 'u-cu', VaiTro: 'user' }, idToken: 't' }), rejectsWith(400));
});

test('model: thiếu mật khẩu chỉ hợp lệ với tài khoản tạo bằng Google', () => {
  const errorsOf = (fields) => new User({ TenDangNhap: 'lan', HoTen: 'Lan', Email: LAN.email, ...fields }).validateSync()?.errors ?? {};
  assert.ok(errorsOf({}).MatKhau);
  assert.deepEqual(errorsOf({ google_id: LAN.googleId, password_set: false }), {});
});
