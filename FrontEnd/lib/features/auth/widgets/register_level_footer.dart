import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import 'form_error_box.dart';

/// Chân bước chọn trình độ: lỗi, câu đồng ý và nút tạo tài khoản. Dùng chung cho đăng
/// ký bằng email và bằng Google.
class RegisterLevelFooter extends StatelessWidget {
  const RegisterLevelFooter({
    super.key,
    required this.level,
    required this.error,
    required this.busy,
    required this.onPressed,
  });

  final String level;
  final String? error;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ContentPane(
        maxWidth: AppContentWidth.form,
        padding: const EdgeInsets.fromLTRB(24, AppSpacing.sm, 24, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error case final error?) FormErrorBox(message: error),
            const RegisterPrivacyNote(),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: CozyPrimaryButton(
                label: 'Bắt đầu từ $level',
                height: 56,
                trailingIcon: CozyIcon.arrowRight,
                busy: busy,
                onPressed: onPressed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Câu đồng ý ngay trên nút tạo tài khoản, dẫn tới chính sách riêng tư (trang
/// mở được khi chưa đăng nhập).
class RegisterPrivacyNote extends StatelessWidget {
  const RegisterPrivacyNote({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.textSecondary);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Tạo tài khoản là bạn đồng ý với', style: style),
        TextButton(
          onPressed: () => context.push('/privacy'),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          child: const Text('Chính sách riêng tư'),
        ),
      ],
    );
  }
}
