import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/email_format.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_header.dart';
import '../widgets/forgot_password_sent.dart';
import '../widgets/form_error_box.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../app/theme/app_tokens.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  /// Lỗi của lần gửi gần nhất, hiện ngay trên ô email.
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().forgotPassword(_emailController.text.trim());
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      // Gửi xong thì cả khối đổi sang [ForgotPasswordSentView], không cần báo thêm.
      _emailSent = error == null;
      _error = error;
    });
  }

  /// Mở thẳng bằng địa chỉ (tải lại trang trên web) thì không có màn nào để
  /// quay lại; pop màn duy nhất sẽ để lại trang trắng.
  void _backToLogin() => context.canPop() ? context.pop() : context.go('/login');

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Quên mật khẩu',
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: _backToLogin,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ContentPane(
              maxWidth: AppContentWidth.form,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: _emailSent
                  ? ForgotPasswordSentView(
                      email: _emailController.text,
                      onResend: () => setState(() => _emailSent = false),
                    )
                  : _buildFormView(),
            ),
          ),
        ),
      ),
      backgroundColor: context.colors.background,
    );
  }

  Widget _buildFormView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            title: 'Đặt lại mật khẩu',
            subtitle: 'Nhập email của bạn để nhận liên kết đặt lại mật khẩu',
          ),
          const SizedBox(height: AppSpacing.xl),
          AuthTicket(
            label: 'Khôi phục tài khoản',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final error?) ...[
                  FormErrorBox(message: error),
                  const SizedBox(height: AppSpacing.lg),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleResetPassword(),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Nhập địa chỉ email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: EmailFormat.validate,
                ),
                const SizedBox(height: AppSpacing.lg),
                CozyPrimaryButton(label: 'Gửi email', busy: _isLoading, onPressed: _handleResetPassword),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Nhớ mật khẩu?'),
              TextButton(
                onPressed: _backToLogin,
                child: const Text('Đăng nhập'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
