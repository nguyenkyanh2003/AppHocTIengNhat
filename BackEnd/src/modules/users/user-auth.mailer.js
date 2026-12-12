import nodemailer from 'nodemailer';

import env from '../../config/env.js';

let sharedTransport = null;

/** Transport thật chỉ được dựng khi cần gửi thư, để import module không cần SMTP. */
const defaultTransport = () => {
  if (!sharedTransport) {
    sharedTransport = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: env.emailUser, pass: env.emailPassword },
    });
  }

  return sharedTransport;
};

/** Họ tên do người dùng tự nhập lúc đăng ký: thoát ký tự HTML trước khi chèn vào thư. */
const escapeHtml = (text) =>
  String(text).replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);

/** Nút màu sage như trong app (AppColors.primary). */
const resetEmailHtml = ({ fullName, resetLink }) => `
        <h2>Yêu cầu khôi phục mật khẩu</h2>
        <p>Xin chào ${escapeHtml(fullName ?? '')},</p>
        <p>Để đặt lại mật khẩu, vui lòng bấm vào nút bên dưới:</p>
        <a href="${resetLink}" style="padding: 10px 15px; background-color: #56705A; color: white; text-decoration: none; border-radius: 8px;">Đặt lại mật khẩu</a>
        <p>Liên kết này hết hạn sau 1 giờ.</p>
        <p>Nếu bạn không yêu cầu đặt lại mật khẩu, hãy bỏ qua thư này.</p>
      `;

/**
 * Gửi thư khôi phục mật khẩu.
 *
 * Nhận `transport` qua tham số để test dùng transport giả; không test nào được
 * chạm SMTP thật. `to` luôn do service truyền vào từ dữ liệu database, mailer
 * không tự đọc địa chỉ từ request.
 */
export const createPasswordResetMailer = ({
  transport,
  emailUser = env.emailUser,
  emailPassword = env.emailPassword,
} = {}) => ({
  isConfigured: () => Boolean(emailUser && emailPassword),

  /** Đăng nhập SMTP rồi thoát, không gửi thư — để kiểm thông tin trong `.env`. */
  verify: () => (transport ?? defaultTransport()).verify(),

  async sendPasswordReset({ to, fullName, resetLink }) {
    await (transport ?? defaultTransport()).sendMail({
      from: emailUser,
      to,
      subject: 'Yêu cầu đặt lại mật khẩu',
      html: resetEmailHtml({ fullName, resetLink }),
    });
  },
});

export const passwordResetMailer = createPasswordResetMailer();

/**
 * Thử đăng nhập Gmail lúc khởi động và chỉ cảnh báo, không chặn server.
 *
 * "Quên mật khẩu" cố ý không báo lỗi SMTP cho người dùng (báo thì lộ email nào
 * có tài khoản), nên nếu không kiểm ở đây thì mật khẩu ứng dụng Gmail hết hạn
 * chỉ lộ ra khi có người phàn nàn không nhận được thư. Trả `true` khi gửi được.
 */
export const warnIfMailerBroken = async ({ mailer = passwordResetMailer, log = console } = {}) => {
  if (!mailer.isConfigured()) {
    log.warn('⚠️  Chưa có EMAIL_USER/EMAIL_PASSWORD trong .env: "Quên mật khẩu" sẽ không gửi được thư.');
    return false;
  }
  try {
    await mailer.verify();
    return true;
  } catch (error) {
    log.warn(`⚠️  Gmail từ chối đăng nhập (${String(error.message).split('\n')[0]}): "Quên mật khẩu" sẽ không gửi được thư.`);
    log.warn('   Tạo mật khẩu ứng dụng mới, thay EMAIL_PASSWORD trong .env, rồi chạy node scripts/check-email.js.');
    return false;
  }
};

export default passwordResetMailer;
