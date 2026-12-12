import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../lessons/models/lesson_level.dart';
import '../providers/auth_provider.dart';
import '../widgets/register_steps.dart';

/// Đăng ký tài khoản, hai bước: thẻ học (tên, email, mật khẩu) rồi trình độ.
/// Tách bước để câu hỏi trình độ có đủ chỗ giải thích, thay vì là ô cuối của
/// một biểu mẫu dài. Số điện thoại, địa chỉ… điền sau ở trang hồ sơ: API đăng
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

  /// 0: thẻ học, 1: trình độ.
  int _step = 0;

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

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _step = 1);
  }

  void _back() {
    if (_step == 1) return setState(() => _step = 0);
    context.canPop() ? context.pop() : context.go('/login');
  }

  Future<void> _handleRegister() async {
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
    final account = RegisterAccountStep(
      formKey: _formKey,
      username: _usernameController,
      fullName: _fullNameController,
      email: _emailController,
      password: _passwordController,
      confirmPassword: _confirmPasswordController,
      onNext: _next,
      onLogin: () => context.go('/login'),
    );

    return PopScope(
      // Nút lùi của hệ thống ở bước 2 đưa về bước 1, không rời màn.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: AppScaffold(
        title: 'Đăng ký',
        chromeless: true,
        backgroundColor: context.colors.background,
        body: SafeArea(
          child: Column(children: [
            ContentWidthLimit(
              maxWidth: AppContentWidth.form,
              child: RegisterStepBar(step: _step, onBack: _back),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: ContentPane(
                  maxWidth: AppContentWidth.form,
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                  child: AnimatedSwitcher(
                    duration: AppDurations.normal,
                    child: _step == 0
                        ? KeyedSubtree(key: const ValueKey('account'), child: account)
                        : RegisterLevelStep(
                            key: const ValueKey('level'),
                            level: _level,
                            onChanged: (level) => setState(() => _level = level),
                          ),
                  ),
                ),
              ),
            ),
            if (_step == 1)
              SafeArea(
                top: false,
                child: ContentPane(
                  maxWidth: AppContentWidth.form,
                  padding: const EdgeInsets.fromLTRB(24, AppSpacing.sm, 24, AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const RegisterPrivacyNote(),
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: CozyPrimaryButton(
                          label: 'Bắt đầu từ $_level',
                          height: 56,
                          trailingIcon: CozyIcon.arrowRight,
                          busy: _isLoading,
                          onPressed: _handleRegister,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
