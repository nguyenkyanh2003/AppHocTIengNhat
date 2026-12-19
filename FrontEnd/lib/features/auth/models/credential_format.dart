/// Bắt chữ có dấu lọt vào tên đăng nhập và mật khẩu.
///
/// Ô mật khẩu che nội dung nên người để bộ gõ tiếng Việt bật (gõ `as` ra `á`)
/// không thấy mình vừa đặt một mật khẩu khác, rồi không đăng nhập lại được ở
/// máy khác. Chỉ **chặn** khi tạo tài khoản hay đặt mật khẩu mới; lúc đăng nhập
/// chỉ nhắc, vì tài khoản cũ lỡ có dấu vẫn phải vào được.
///
/// Cùng quy tắc với `BackEnd/src/modules/users/user.schema.js`.
abstract final class CredentialFormat {
  /// Chữ Latinh có dấu (gồm cả đ, ơ, ư) và dấu rời mà vài bộ gõ gửi riêng.
  static final _accented = RegExp(r'[\u00C0-\u024F\u0300-\u036F\u1E00-\u1EFF]');
  static final _username = RegExp(r'^[A-Za-z0-9._]+$');

  static const passwordAccentError = 'Mật khẩu đang có dấu, hãy tắt bộ gõ tiếng Việt';

  static bool hasAccent(String value) => _accented.hasMatch(value);

  /// Validator ô tên đăng nhập khi **tạo** tài khoản: `null` là hợp lệ.
  static String? validateNewUsername(String? value) {
    final username = value?.trim() ?? '';
    if (username.isEmpty) return 'Vui lòng nhập tên đăng nhập';
    if (username.length < 3) return 'Tên đăng nhập phải có ít nhất 3 ký tự';
    if (!_username.hasMatch(username)) {
      return 'Chỉ dùng chữ không dấu, số, dấu chấm và gạch dưới';
    }
    return null;
  }

  /// Lời báo khi mật khẩu **mới** có dấu; `null` là không có dấu.
  static String? newPasswordAccent(String value) => hasAccent(value) ? passwordAccentError : null;
}
