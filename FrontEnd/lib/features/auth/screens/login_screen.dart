import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../../../app/state/provider_reset_service.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../app/theme/app_typography.dart';
import '../widgets/auth_header.dart';
import '../widgets/login_form_fields.dart';
import '../widgets/login_actions.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  /// Lỗi của lần đăng nhập gần nhất, hiện ngay trong form.
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Xử lý đăng nhập
  Future<void> _handleLogin() async {
    setState(() => _error = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Reset tất cả providers trước khi login (clear dữ liệu user cũ)
    ProviderResetService.resetAllProviders(context);

    // Gọi API login
    final error = await context.read<AuthProvider>().login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) return;

    if (error == null) {
      // Đăng nhập thành công
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng nhập thành công!'),
          backgroundColor: AppColors.successStrong,
          duration: Duration(seconds: 2),
        ),
      );

      // Finish autofill context để browser lưu thông tin
      TextInput.finishAutofillContext();

      // Clear controllers for security
      _usernameController.clear();
      _passwordController.clear();
      // Không tự chuyển trang: router nghe AuthProvider và đưa về trang định
      // mở (`AppRouter.resolveRedirect`), thay cả stack nên Back không quay
      // lại màn đăng nhập.
    } else {
      // Chỉ clear password khi login thất bại (giữ nguyên username).
      // Lỗi hiện ở khối ngay trong form, không bắn thêm SnackBar: hai chỗ báo
      // cùng một lỗi làm người dùng tưởng có hai vấn đề khác nhau.
      _passwordController.clear();
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContentPane(
            maxWidth: AppContentWidth.form,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandLockup(),
                    const SizedBox(height: 28),
                    AuthHeader(
                      title: AuthHeader.greeting(),
                      subtitle: 'Pha một tách trà, mình học mười phút thôi.',
                    ),
                    const SizedBox(height: 24),
                    AuthTicket(
                      label: 'Thẻ học của bạn',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error case final error? when error.isNotEmpty) _ErrorBanner(error),
                          LoginFormFields(
                            usernameController: _usernameController,
                            passwordController: _passwordController,
                            obscurePassword: _obscurePassword,
                            handleLogin: _handleLogin,
                            togglePassword: _togglePassword,
                          ),
                          const SizedBox(height: 4),
                          const LoginForgotPasswordLink(),
                          const SizedBox(height: 8),
                          LoginButton(handleLogin: _handleLogin),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    const LoginNewcomerActions(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _togglePassword() =>
      setState(() => _obscurePassword = !_obscurePassword);
}

/// Lỗi đăng nhập ngay trong thẻ: nền đỏ nhạt, chữ mực chính để đọc được —
/// không phải một mảng đỏ rỗng, và không kèm SnackBar báo trùng.
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.10),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: colors.readable(colors.error), size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w600, color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
