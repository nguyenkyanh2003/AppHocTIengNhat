import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/email_format.dart';
import '../widgets/auth_header.dart';
import '../widgets/level_choice_field.dart';
import '../models/password_policy.dart';
import '../providers/auth_provider.dart';
import '../widgets/password_form_field.dart';

/// Đăng ký tài khoản. Số điện thoại, địa chỉ… điền sau ở trang hồ sơ: API đăng
/// ký chỉ nhận tên đăng nhập, họ tên, email, mật khẩu và trình độ.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  /// Trình độ JLPT gửi kèm lúc đăng ký; N5 là mức bắt đầu.
  String _level = kJlptLevels.first;
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    // `register` không ném: thất bại (trùng tên, mất mạng…) trả câu báo lỗi.
    final error = await context.read<AuthProvider>().register(
      _usernameController.text,
      _fullNameController.text,
      _emailController.text,
      _passwordController.text,
      level: _level,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error == null ? 'Đăng ký thành công!' : 'Đăng ký thất bại: $error'),
        backgroundColor: error == null ? AppColors.successStrong : AppColors.errorStrong,
      ),
    );
    if (error == null) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: AppSpacing.lg);
    return AppScaffold(
      title: 'Đăng ký',
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContentPane(
            maxWidth: AppContentWidth.form,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  const AuthHeader(
                    title: 'Tạo tài khoản mới',
                    subtitle: 'Vài câu thôi, rồi bắt đầu học được ngay.',
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  TextFormField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Tên người dùng',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Vui lòng nhập tên người dùng';
                      if (value.length < 3) return 'Tên người dùng phải có ít nhất 3 ký tự';
                      return null;
                    },
                  ),
                  gap,
                  TextFormField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'Họ và Tên',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.isEmpty ? 'Vui lòng nhập họ và tên' : null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  gap,
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: EmailFormat.validate,
                  ),
                  gap,
                  PasswordFormField(
                    controller: _passwordController,
                    labelText: 'Mật khẩu',
                    helperText: l10n.passwordMinHint(PasswordPolicy.minLength),
                    prefixIcon: Icons.lock,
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
                    controller: _confirmPasswordController,
                    labelText: 'Xác nhận mật khẩu',
                    prefixIcon: Icons.lock_outline,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Vui lòng xác nhận mật khẩu';
                      if (value != _passwordController.text) return 'Mật khẩu không khớp';
                      return null;
                    },
                  ),
                  gap,
                  LevelChoiceField(
                    value: _level,
                    onChanged: (level) => setState(() => _level = level),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    ),
                    child: _isLoading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Đăng ký', style: TextStyle(fontSize: AppTypography.body)),
                  ),
                  gap,
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Đã có tài khoản?'),
                      TextButton(onPressed: () => context.go('/login'), child: const Text('Đăng nhập')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
