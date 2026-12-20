/// Tên đăng nhập và email định đăng ký đã có người dùng hay chưa.
class RegistrationCheck {
  const RegistrationCheck({required this.usernameTaken, required this.emailTaken});

  factory RegistrationCheck.fromJson(Map<String, dynamic> json) => RegistrationCheck(
        usernameTaken: json['username_taken'] == true,
        emailTaken: json['email_taken'] == true,
      );

  final bool usernameTaken;
  final bool emailTaken;
}
