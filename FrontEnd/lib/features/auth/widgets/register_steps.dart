import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/email_format.dart';
import '../models/password_policy.dart';
import 'auth_header.dart';
import 'level_choice_field.dart';
import 'password_form_field.dart';

/// Đầu màn đăng ký: nút lùi, thanh hai đoạn và "1/2".
class RegisterStepBar extends StatelessWidget {
  const RegisterStepBar({super.key, required this.step, required this.onBack});

  final int step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 22, 0),
      child: Row(
        children: [
          CozyIconButton(
            icon: CozyIcon.back,
            tooltip: step == 0 ? 'Quay lại' : 'Về bước trước',
            onPressed: onBack,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: SegmentBar(
              total: 2,
              done: step + 1,
              height: 5,
              gap: 4,
              semanticLabel: 'Bước ${step + 1} trên 2',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ExcludeSemantics(
            child: Text('${step + 1}/2',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: context.colors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// Bước 1: thẻ học với tên, họ tên, email và mật khẩu.
class RegisterAccountStep extends StatelessWidget {
  const RegisterAccountStep({
    super.key,
    required this.formKey,
    required this.username,
    required this.fullName,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.onNext,
    required this.onLogin,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController username;
  final TextEditingController fullName;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirmPassword;
  final VoidCallback onNext;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: AppSpacing.lg);
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            title: 'Làm thẻ học mới',
            subtitle: 'Vài câu thôi, rồi bắt đầu học được ngay.',
          ),
          const SizedBox(height: 24),
          AuthTicket(
            label: 'Thẻ học mới',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: username,
                  style: authFieldText(context),
                  textInputAction: TextInputAction.next,
                  decoration: authFieldDecoration(context, label: 'Tên người dùng'),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Vui lòng nhập tên người dùng';
                    if (value.length < 3) return 'Tên người dùng phải có ít nhất 3 ký tự';
                    return null;
                  },
                ),
                gap,
                TextFormField(
                  controller: fullName,
                  style: authFieldText(context),
                  textInputAction: TextInputAction.next,
                  decoration: authFieldDecoration(context, label: 'Họ và Tên'),
                  validator: (value) => value == null || value.isEmpty ? 'Vui lòng nhập họ và tên' : null,
                  textCapitalization: TextCapitalization.words,
                ),
                gap,
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  style: authFieldText(context),
                  decoration: authFieldDecoration(context, label: 'Email'),
                  validator: EmailFormat.validate,
                ),
                gap,
                PasswordFormField(
                  controller: password,
                  labelText: 'Mật khẩu',
                  helperText: l10n.passwordMinHint(PasswordPolicy.minLength),
                  prefixIcon: Icons.lock_outline,
                  decorate: (context, toggle) => authFieldDecoration(context,
                      label: 'Mật khẩu', helper: l10n.passwordMinHint(PasswordPolicy.minLength), suffix: toggle),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
                    if (value.length < PasswordPolicy.minLength) {
                      return l10n.passwordMinLength(PasswordPolicy.minLength);
                    }
                    return null;
                  },
                ),
                gap,
                PasswordFormField(
                  controller: confirmPassword,
                  labelText: 'Xác nhận mật khẩu',
                  prefixIcon: Icons.lock_outline,
                  decorate: (context, toggle) =>
                      authFieldDecoration(context, label: 'Xác nhận mật khẩu', suffix: toggle),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Vui lòng xác nhận mật khẩu';
                    if (value != password.text) return 'Mật khẩu không khớp';
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                CozyPrimaryButton(label: 'Tiếp tục', trailingIcon: CozyIcon.arrowRight, onPressed: onNext),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Đã có tài khoản?',
                  style: AppTypography.ui(size: 15, color: context.colors.textSecondary)),
              CozyTextLink(label: 'Đăng nhập', onPressed: onLogin),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bước 2: "Bạn đang ở đâu với tiếng Nhật?" — kệ sách và năm hàng trình độ.
class RegisterLevelStep extends StatelessWidget {
  const RegisterLevelStep({super.key, required this.level, required this.onChanged});

  final String level;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Bạn đang ở đâu\nvới tiếng Nhật?',
              style: AppTypography.ui(size: 26, weight: FontWeight.w800, color: colors.textPrimary, height: 1.25)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'JLPT chia làm 5 cấp, N5 dễ nhất, N1 khó nhất. Chọn chưa đúng cũng không sao, '
          'đổi lại được trong hồ sơ.',
          style: AppTypography.ui(size: 14, color: colors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: AppSpacing.sm),
        LevelChoiceField(value: level, onChanged: onChanged),
      ],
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
