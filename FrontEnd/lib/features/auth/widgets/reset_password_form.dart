import 'package:flutter/material.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/credential_format.dart';
import '../models/password_policy.dart';
import 'form_error_box.dart';

/// Form nhập mật khẩu mới của luồng khôi phục mật khẩu.
///
/// Chỉ trình bày và kiểm tra dữ liệu nhập; việc gọi service do màn hình đảm nhận.
class ResetPasswordForm extends StatefulWidget {
  const ResetPasswordForm({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
    this.errorMessage,
  });

  final bool isSubmitting;
  final String? errorMessage;
  final Future<void> Function(String newPassword) onSubmit;

  @override
  State<ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends State<ResetPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(_passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.errorMessage != null) ...[
            FormErrorBox(message: widget.errorMessage!),
            const SizedBox(height: AppSpacing.lg),
          ],
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Mật khẩu mới',
              // Ngưỡng chung với backend (`PasswordPolicy`), nếu lệch thì
              // form báo hợp lệ rồi server vẫn trả 400.
              hintText: AppLocalizations.of(context)
                  .passwordMinHint(PasswordPolicy.minLength),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập mật khẩu mới';
              }
              if (value.length < PasswordPolicy.minLength) {
                return AppLocalizations.of(context)
                    .passwordMinLength(PasswordPolicy.minLength);
              }
              return CredentialFormat.newPasswordAccent(value);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: 'Nhập lại mật khẩu mới',
              prefixIcon: const Icon(Icons.lock_reset),
              suffixIcon: IconButton(
                tooltip: _obscureConfirm ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (value) {
              if (value != _passwordController.text) {
                return 'Mật khẩu nhập lại không khớp';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: widget.isSubmitting ? null : _submit,
            child: widget.isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Đặt lại mật khẩu'),
          ),
        ],
      ),
    );
  }
}
