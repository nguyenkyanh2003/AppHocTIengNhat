/**
 * Hồ sơ người dùng trả ra ngoài, dùng chung cho đăng nhập, hồ sơ và trang quản trị.
 *
 * `password_set` cho app biết tài khoản chỉ đăng nhập bằng Google. Bỏ mật khẩu, version
 * phiên và mã Google (định danh của Google).
 */
export const publicUser = (user) => {
  if (!user) return null;
  const {
    MatKhau: _password,
    google_id: _googleId,
    tokenVersion: _version,
    ...rest
  } = user;
  return rest;
};
