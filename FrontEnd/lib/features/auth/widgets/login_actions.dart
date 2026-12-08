import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../providers/auth_provider.dart';

/// Liên kết quên mật khẩu, canh phải dưới ô mật khẩu.
///
/// Không có ô "Ghi nhớ đăng nhập": phiên luôn được giữ tới khi người dùng đăng
/// xuất, nên một ô như vậy sẽ không làm gì.
class LoginForgotPasswordLink extends StatelessWidget {
  const LoginForgotPasswordLink({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => context.push('/forgot-password'),
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: context.colors.textSecondary,
          textStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700),
        ),
        child: const Text('Quên mật khẩu?'),
      ),
    );
  }
}

/// Nút "Vào học", tự hiện trạng thái đang gửi.
class LoginButton extends StatelessWidget {
  const LoginButton({super.key, required this.handleLogin});

  final Future<void> Function() handleLogin;

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((auth) => auth.isBusy);
    return CozyPrimaryButton(label: 'Vào học', height: 54, busy: busy, onPressed: handleLogin);
  }
}

/// Lối sang màn đăng ký, ở chân màn: "Lần đầu ghé quán?" — làm thẻ học mới.
class LoginRegisterButton extends StatelessWidget {
  const LoginRegisterButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Text('Lần đầu ghé quán?',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        TextButton(
          onPressed: () => context.push('/register'),
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            foregroundColor: colors.primary,
            textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800),
          ),
          child: const Text('Làm thẻ học mới'),
        ),
      ],
    );
  }
}
