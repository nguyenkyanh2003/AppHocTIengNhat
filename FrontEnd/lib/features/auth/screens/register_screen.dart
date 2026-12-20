import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/form_validation.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/credential_format.dart';
import '../models/email_format.dart';
import '../providers/auth_provider.dart';
import '../widgets/form_error_box.dart';
import '../widgets/register_steps.dart';

/// Đăng ký tài khoản, hai bước: thẻ học (tên, email, mật khẩu) rồi trình độ.
/// Tách bước để câu hỏi trình độ có đủ chỗ giải thích, thay vì là ô cuối của
/// một biểu mẫu dài. Số điện thoại, địa chỉ… điền sau ở trang hồ sơ: API đăng
/// ký chỉ nhận tên đăng nhập, họ tên, email, mật khẩu và trình độ.
///
/// Mọi lỗi của thẻ học phải báo ngay ở bước 1, dưới đúng ô sai — kể cả tên hay
/// email đã có người dùng, điều chỉ server biết. Sang bước 2 nghĩa là thẻ học
/// đã ổn.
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

  /// Đang hỏi server tên và email còn trống không (bước 1) hoặc đang tạo tài
  /// khoản (bước 2).
  bool _busy = false;

  /// Lỗi không thuộc về ô nào (mất mạng, server hỏng), hiện trên nút của bước.
  String? _error;

  /// Tên và email server vừa báo là đã có người dùng.
  String? _takenUsername;
  String? _takenEmail;

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _username => _usernameController.text.trim();
  String get _email => _emailController.text.trim().toLowerCase();

  String? _validateUsername(String? value) =>
      CredentialFormat.validateNewUsername(value) ??
      (_username == _takenUsername ? 'Tên này đã có người dùng, hãy chọn tên khác' : null);

  String? _validateEmail(String? value) =>
      EmailFormat.validate(value) ??
      (_email == _takenEmail ? 'Email này đã có tài khoản, hãy đăng nhập hoặc dùng email khác' : null);

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (!validateForm(_formKey)) return;

    final (username, email) = (_username, _email);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AuthProvider>().checkRegistration(username, email);
    if (!mounted) return;
    final check = result.valueOrNull;
    setState(() {
      _busy = false;
      _error = result.errorOrNull;
      if (check?.usernameTaken ?? false) _takenUsername = username;
      if (check?.emailTaken ?? false) _takenEmail = email;
    });
    if (check != null && validateForm(_formKey)) setState(() => _step = 1);
  }

  void _toAccountStep() => setState(() {
        _step = 0;
        _error = null;
      });

  void _back() {
    if (_step == 1) return _toAccountStep();
    context.canPop() ? context.pop() : context.go('/login');
  }

  Future<void> _handleRegister() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    // `register` không ném: thất bại (trùng tên, mất mạng…) trả câu báo lỗi.
    final error = await context.read<AuthProvider>().register(
          _usernameController.text,
          _fullNameController.text,
          _emailController.text,
          _passwordController.text,
          level: _level,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error != null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tạo tài khoản xong rồi. Đăng nhập để bắt đầu học nhé!'),
        backgroundColor: AppColors.successStrong,
      ),
    );
    context.go('/login');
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
      validateUsername: _validateUsername,
      validateEmail: _validateEmail,
      error: _step == 0 ? _error : null,
      busy: _busy,
      onNext: _next,
      onLogin: () => context.go('/login'),
    );

    return PopScope(
      // Nút lùi của hệ thống ở bước 2 đưa về bước 1, không rời màn.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toAccountStep();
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
                      if (_error case final error?) FormErrorBox(message: error),
                      const RegisterPrivacyNote(),
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: CozyPrimaryButton(
                          label: 'Bắt đầu từ $_level',
                          height: 56,
                          trailingIcon: CozyIcon.arrowRight,
                          busy: _busy,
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
