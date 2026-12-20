/**
 * Hồ sơ người dùng trả ra ngoài, dùng chung cho đăng nhập, hồ sơ và trang quản trị.
 *
 * `password_set` cho app biết tài khoản chỉ đăng nhập bằng Google. Tài khoản tạo trước
 * khi có trường này đều có mật khẩu. Mã Google là định danh của Google nên không trả ra.
 *
 * Bỏ mật khẩu, version phiên, khoá nội bộ của Mongoose và bốn trường thống kê đời
 * cũ (`DiemTichLuy`, `StreakHienTai`, `StreakDaiNhat`, `TongThoiGianHoc`) mà không
 * luồng nào còn ghi — trả ra thì màn hình hiện 0 mãi. XP và chuỗi ngày thật nằm ở
 * `UserStreak`.
 */
export const publicUser = (user) => {
  if (!user) return null;
  const {
    MatKhau: _password,
    google_id: _googleId,
    tokenVersion: _version,
    __v: _v,
    DiemTichLuy: _xp,
    StreakHienTai: _streak,
    StreakDaiNhat: _longest,
    TongThoiGianHoc: _studyTime,
    ...rest
  } = user;
  return { ...rest, password_set: user.password_set !== false };
};
