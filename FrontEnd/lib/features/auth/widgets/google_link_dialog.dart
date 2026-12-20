import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../providers/auth_provider.dart';
import 'form_error_box.dart';
import 'password_form_field.dart';

/// Email Google trùng một tài khoản Mixi: hỏi mật khẩu của tài khoản đó một lần để nối.
///
/// Nối xong là đã đăng nhập, router tự chuyển trang. Bấm ra ngoài không đóng hộp thoại,
/// để không mất mật khẩu đang gõ.
Future<void> showGoogleLinkDialog(BuildContext context, {required String idToken, required String email}) async {
  final forgot = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => GoogleLinkDialog(idToken: idToken, email: email),
  );
  if (forgot == true && context.mounted) unawaited(context.push('/forgot-password'));
}

/// Trả `true` khi người dùng chọn "Quên mật khẩu?".
class GoogleLinkDialog extends StatefulWidget {
  const GoogleLinkDialog({super.key, required this.idToken, required this.email});

  final String idToken;
  final String email;

  @override
  State<GoogleLinkDialog> createState() => _GoogleLinkDialogState();
}

class _GoogleLinkDialogState extends State<GoogleLinkDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _linking = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _linking = true;
      _error = null;
    });
    final result = await context.read<AuthProvider>().signInWithGoogle(widget.idToken, password: _password.text);
    if (!mounted) return;
    final error = result.errorOrNull;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _linking = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Email này đã có tài khoản'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${widget.email} đang dùng cho một tài khoản Mixi. Nhập mật khẩu của tài khoản đó một lần để nối '
                  'với Google; từ lần sau chỉ cần bấm nút Google.'),
              const SizedBox(height: AppSpacing.lg),
              PasswordFormField(
                controller: _password,
                labelText: 'Mật khẩu Mixi',
                prefixIcon: Icons.lock_outline,
                validator: (value) => (value ?? '').isEmpty ? 'Vui lòng nhập mật khẩu' : null,
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: FormErrorBox(message: error),
                ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: _linking ? null : () => Navigator.pop(context, true),
                child: const Text('Quên mật khẩu?'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _linking ? null : () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: _linking ? null : _link,
          child: Text(_linking ? 'Đang nối…' : 'Nối và vào học'),
        ),
      ],
    );
  }
}
