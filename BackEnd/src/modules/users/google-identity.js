import { OAuth2Client } from 'google-auth-library';

import env from '../../config/env.js';
import { ApiError } from '../../shared/http/api-error.js';

const GOOGLE_ISSUERS = ['accounts.google.com', 'https://accounts.google.com'];

/** Cùng một mã cho mọi lý do token hỏng: người dùng chỉ cần bấm lại nút Google. */
const invalidToken = () =>
  ApiError.unauthorized('Chưa xác nhận được tài khoản Google. Hãy bấm đăng nhập lại.', { code: 'INVALID_GOOGLE_TOKEN' });

/**
 * Kiểm ID token mà Google cấp cho người vừa chọn tài khoản.
 *
 * Chữ ký, `aud` (token cấp cho đúng ứng dụng này), `iss` và hạn dùng do thư viện
 * của Google kiểm. Token cấp cho ứng dụng khác mà lọt qua thì chủ ứng dụng đó vào
 * được tài khoản của người học.
 */
export const createGoogleIdentity = ({ clientId = env.googleClientId, client = new OAuth2Client() } = {}) => ({
  async verify(idToken) {
    if (!clientId) {
      throw new ApiError(503, 'Đăng nhập bằng Google chưa được cấu hình.', { code: 'GOOGLE_NOT_CONFIGURED' });
    }

    // Không tải được khoá công khai là lỗi mạng của máy chủ, không phải token sai.
    let certs;
    try {
      ({ certs } = await client.getFederatedSignonCertsAsync());
    } catch (error) {
      console.error(`Không tải được khoá công khai của Google: ${error.message}`);
      throw new ApiError(503, 'Chưa liên lạc được với Google. Vui lòng thử lại.', { code: 'GOOGLE_UNAVAILABLE' });
    }

    let payload;
    try {
      const ticket = await client.verifySignedJwtWithCertsAsync(idToken, certs, clientId, GOOGLE_ISSUERS);
      payload = ticket.getPayload();
    } catch {
      // Lỗi của thư viện chép nguyên token vào message nên không ghi log.
      throw invalidToken();
    }

    // Email là thứ dùng để tìm tài khoản cũ cần nối, nên phải là email đã xác minh.
    if (!payload?.sub || !payload.email || payload.email_verified !== true) throw invalidToken();

    return { googleId: payload.sub, email: payload.email.toLowerCase(), name: payload.name?.trim() ?? '' };
  },
});

export const googleIdentity = createGoogleIdentity();
