import 'credential_format.dart';

/// Kiểm ô email của form đăng ký và quên mật khẩu trước khi gửi lên server.
///
/// Dùng đúng biểu thức của `z.email()` trong `BackEnd/src/modules/users/user.schema.js`.
/// Chặt hơn server thì chủ địa chỉ như `lan+jp@gmail.com` hay đuôi `.education`
/// không đăng ký hay lấy lại mật khẩu được; lỏng hơn thì địa chỉ sai chỉ bị chặn ở
/// server, và form báo một câu chung chung không chỉ ra ô nào.
abstract final class EmailFormat {
  static final _pattern = RegExp(
      r"^(?:[A-Za-z0-9_'+\-]+\.)*[A-Za-z0-9_'+\-]*[A-Za-z0-9_+-]@(?:[A-Za-z0-9][A-Za-z0-9\-]*\.)+[A-Za-z]{2,}$");

  /// Validator cho `TextFormField`: `null` là hợp lệ.
  static String? validate(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Vui lòng nhập email';
    if (CredentialFormat.hasAccent(email)) return 'Email đang có dấu, hãy tắt bộ gõ tiếng Việt';
    if (!_pattern.hasMatch(email)) return 'Email không hợp lệ, ví dụ đúng: ten@gmail.com';
    return null;
  }
}
