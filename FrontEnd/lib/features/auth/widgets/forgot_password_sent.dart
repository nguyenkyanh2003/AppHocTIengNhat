import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Đã gửi liên kết đặt lại mật khẩu tới [email]: Yuzu ngồi chờ thư, một câu
/// báo, địa chỉ đã gửi và lối quay lại.
class ForgotPasswordSentView extends StatelessWidget {
  const ForgotPasswordSentView({super.key, required this.email, required this.onResend});

  final String email;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: ExcludeSemantics(child: YuzuMascot(pose: YuzuPose.sit, size: 140, semanticLabel: 'Mèo Yuzu')),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Email đã được gửi!',
          style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Chúng tôi đã gửi liên kết đặt lại mật khẩu đến email của bạn.',
          style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          email,
          style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.primaryStrong),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xxl),
        CozyPrimaryButton(label: 'Quay lại đăng nhập', onPressed: () => context.canPop() ? context.pop() : context.go('/login')),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: onResend, child: const Text('Không nhận được email? Gửi lại')),
      ],
    );
  }
}
