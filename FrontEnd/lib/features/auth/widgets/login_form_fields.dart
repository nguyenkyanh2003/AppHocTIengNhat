import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/credential_format.dart';
import 'auth_header.dart';

/// Ô tên đăng nhập và mật khẩu, kiểu dòng kẻ vở trong thẻ học.
///
/// Thấy chữ có dấu thì nhắc dưới ô chứ không chặn: tài khoản cũ lỡ đặt tên hay
/// mật khẩu có dấu vẫn phải đăng nhập được.
class LoginFormFields extends StatelessWidget {
  const LoginFormFields({
    super.key,
    required this.usernameController,
    required this.passwordController,
    required this.obscurePassword,
    required this.handleLogin,
    required this.togglePassword,
  });

  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final Future<void> Function() handleLogin;
  final VoidCallback togglePassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: usernameController,
          builder: (context, _) => TextFormField(
            controller: usernameController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            style: authFieldText(context),
            decoration: authFieldDecoration(
              context,
              label: 'Tên đăng nhập',
              helper: CredentialFormat.hasAccent(usernameController.text)
                  ? 'Tên đang có dấu, kiểm tra lại bộ gõ tiếng Việt'
                  : null,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập tên đăng nhập';
              }
              if (value.trim().length < 3) {
                return 'Tên đăng nhập phải có ít nhất 3 ký tự';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 18),
        ListenableBuilder(
          listenable: passwordController,
          builder: (context, _) => TextFormField(
            controller: passwordController,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => handleLogin(),
            style: authFieldText(context),
            decoration: authFieldDecoration(
              context,
              label: 'Mật khẩu',
              helper: CredentialFormat.hasAccent(passwordController.text)
                  ? 'Mật khẩu đang có dấu, kiểm tra lại bộ gõ tiếng Việt'
                  : null,
              suffix: IconButton(
                tooltip: obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                icon: Icon(obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                color: context.colors.textSecondary,
                onPressed: togglePassword,
              ),
            ),
            // Chỉ bắt buộc nhập, không kiểm độ dài: tài khoản cũ đặt mật khẩu
            // ngắn hơn quy định hiện tại vẫn phải đăng nhập được; đúng sai do server.
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập mật khẩu';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}
