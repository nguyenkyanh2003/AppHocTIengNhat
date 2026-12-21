import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_brand.dart';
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

/// Hai lối cho người mới ở chân màn: tạo tài khoản, và học thử bảng chữ cái
/// không cần tài khoản.
class LoginNewcomerActions extends StatelessWidget {
  const LoginNewcomerActions({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Lần đầu trải nghiệm $appName?',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        const SizedBox(height: AppSpacing.sm),
        CozyOutlineButton(
          label: 'Tạo tài khoản miễn phí',
          foreground: colors.primary,
          height: 54,
          onPressed: () => context.push('/register'),
        ),
        const SizedBox(height: AppSpacing.xs),
        Center(
          child: CozyTextLink(
            label: 'Học thử bảng chữ cái, chưa cần tài khoản',
            onPressed: () => context.push('/kana'),
          ),
        ),
      ],
    );
  }
}
