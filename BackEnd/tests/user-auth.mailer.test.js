import assert from 'node:assert/strict';
import test from 'node:test';

import { createPasswordResetMailer, warnIfMailerBroken } from '../src/modules/users/user-auth.mailer.js';

const fakeTransport = () => {
  const sent = [];
  let verified = 0;
  return {
    sent,
    get verified() {
      return verified;
    },
    async sendMail(message) {
      sent.push(message);
    },
    async verify() {
      verified += 1;
      return true;
    },
  };
};

test('thư đặt lại mật khẩu gửi từ tài khoản cấu hình, kèm link và tên người nhận', async () => {
  const transport = fakeTransport();
  const mailer = createPasswordResetMailer({ transport, emailUser: 'app@example.com', emailPassword: 'x' });

  await mailer.sendPasswordReset({
    to: 'lan@example.com',
    fullName: 'Lê Lan',
    resetLink: 'http://localhost:8080/#/reset-password?token=abc',
  });

  const [message] = transport.sent;
  assert.equal(message.from, 'app@example.com');
  assert.equal(message.to, 'lan@example.com');
  assert.match(message.html, /Lê Lan/);
  assert.match(message.html, /href="http:\/\/localhost:8080\/#\/reset-password\?token=abc"/);
});

test('kiểm cấu hình SMTP chỉ đăng nhập, không gửi thư', async () => {
  const transport = fakeTransport();
  const mailer = createPasswordResetMailer({ transport, emailUser: 'app@example.com', emailPassword: 'x' });

  await mailer.verify();

  assert.equal(transport.verified, 1);
  assert.equal(transport.sent.length, 0);
});

test('thiếu tài khoản hoặc mật khẩu thì coi là chưa cấu hình', () => {
  assert.equal(createPasswordResetMailer({ emailUser: 'app@example.com', emailPassword: '' }).isConfigured(), false);
  assert.equal(createPasswordResetMailer({ emailUser: '', emailPassword: 'x' }).isConfigured(), false);
  assert.equal(createPasswordResetMailer({ emailUser: 'app@example.com', emailPassword: 'x' }).isConfigured(), true);
});

test('họ tên trong thư được thoát ký tự HTML', async () => {
  const transport = fakeTransport();
  const mailer = createPasswordResetMailer({ transport, emailUser: 'app@example.com', emailPassword: 'x' });

  await mailer.sendPasswordReset({ to: 'a@example.com', fullName: '<b>Lan</b>', resetLink: 'http://x/#/r?token=1' });

  assert.match(transport.sent[0].html, /&lt;b&gt;Lan&lt;\/b&gt;/);
  assert.doesNotMatch(transport.sent[0].html, /<b>Lan<\/b>/);
});

const recorder = () => {
  const warnings = [];
  return { warnings, log: { warn: (line) => warnings.push(line) } };
};

test('lúc khởi động: Gmail nhận tài khoản thì im lặng', async () => {
  const { warnings, log } = recorder();
  const mailer = createPasswordResetMailer({ transport: fakeTransport(), emailUser: 'app@example.com', emailPassword: 'x' });

  assert.equal(await warnIfMailerBroken({ mailer, log }), true);
  assert.deepEqual(warnings, []);
});

test('lúc khởi động: Gmail từ chối (535) hoặc thiếu cấu hình thì cảnh báo, không ném lỗi', async () => {
  const rejected = recorder();
  const transport = { verify: async () => { throw new Error('Invalid login: 535-5.7.8 Username and Password not accepted\nmore'); } };
  const broken = createPasswordResetMailer({ transport, emailUser: 'app@example.com', emailPassword: 'sai' });

  assert.equal(await warnIfMailerBroken({ mailer: broken, log: rejected.log }), false);
  assert.match(rejected.warnings[0], /535-5\.7\.8/);
  assert.doesNotMatch(rejected.warnings[0], /more/, 'chỉ dòng đầu của lỗi');
  assert.match(rejected.warnings[1], /check-email\.js/);

  const missing = recorder();
  const unconfigured = createPasswordResetMailer({ emailUser: '', emailPassword: '' });
  assert.equal(await warnIfMailerBroken({ mailer: unconfigured, log: missing.log }), false);
  assert.match(missing.warnings[0], /EMAIL_USER/);
});
