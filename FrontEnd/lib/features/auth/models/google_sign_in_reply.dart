import '../../../shared/models/user.dart';

/// Server trả lời một lần bấm nút Google.
sealed class GoogleSignInReply {
  const GoogleSignInReply();

  factory GoogleSignInReply.fromJson(Map<String, dynamic> json) => switch (json['status']) {
        'signup_required' => GoogleSignupRequired(email: json['email'] as String),
        'link_required' => GoogleLinkRequired(email: json['email'] as String),
        _ => GoogleSignedIn(User.fromJson(Map<String, dynamic>.from(json['user'] as Map))),
      };
}

/// Đã vào tài khoản.
final class GoogleSignedIn extends GoogleSignInReply {
  const GoogleSignedIn(this.user);

  final User user;
}

/// Người mới: cần chọn trình độ trước khi tạo tài khoản.
final class GoogleSignupRequired extends GoogleSignInReply {
  const GoogleSignupRequired({required this.email});

  final String email;
}

/// Email này đã có tài khoản Mixi: cần mật khẩu của tài khoản đó một lần để nối.
final class GoogleLinkRequired extends GoogleSignInReply {
  const GoogleLinkRequired({required this.email});

  final String email;
}
