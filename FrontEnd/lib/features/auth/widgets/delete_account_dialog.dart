import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/state/provider_reset_service.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_messenger.dart';
import '../providers/auth_provider.dart';
import 'google_sign_in_button.dart';
import 'password_form_field.dart';

/// Hỏi lại rồi xoá vĩnh viễn tài khoản đang đăng nhập.
///
/// Xoá kéo theo mọi dữ liệu học và không lấy lại được, nên hộp thoại nói rõ
/// những gì sẽ mất và bắt nhập lại mật khẩu, hoặc chọn lại tài khoản Google nếu tài
/// khoản không có mật khẩu (server kiểm lại). Bấm ra ngoài
/// không đóng hộp thoại, để không mất mật khẩu đang gõ; Esc vẫn đóng.
Future<void> showDeleteAccountDialog(BuildContext context) async {
  final messenger = appMessengerOf(context);
  final deleted = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => const DeleteAccountDialog(),
  );
  if (deleted != true || !context.mounted) return;
  // Dữ liệu của tài khoản vừa xoá không được còn lại cho người đăng nhập sau.
  ProviderResetService.resetAllProviders(context);
  context.go('/login');
  messenger.showSnackBar(const SnackBar(content: Text('Đã xoá tài khoản và toàn bộ dữ liệu học.')));
}

/// Hộp thoại xác nhận; trả `true` khi tài khoản đã bị xoá.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  late final bool _hasPassword = context.read<AuthProvider>().user?.hasPassword ?? true;

  /// Google vừa xác nhận chủ tài khoản; chỉ dùng khi tài khoản không có mật khẩu.
  String? _googleToken;
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final error = await (_hasPassword
        ? auth.deleteAccount(password: _password.text)
        : auth.deleteAccount(googleToken: _googleToken));
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _deleting = false;
      _error = error;
      // Chọn nhầm tài khoản Google thì phải chọn lại.
      _googleToken = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      title: const Text('Xoá tài khoản?'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tài khoản cùng mọi dữ liệu học sẽ bị xoá vĩnh viễn: tiến độ bài học, lịch ôn, '
                'kết quả bài tập và thi thử, chuỗi ngày, huy hiệu, sổ tay, báo cáo và yêu cầu đã gửi. '
                'Không khôi phục được.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_hasPassword)
                PasswordFormField(
                  controller: _password,
                  labelText: 'Nhập lại mật khẩu',
                  prefixIcon: Icons.lock_outline,
                  validator: (value) => (value ?? '').isEmpty ? 'Vui lòng nhập mật khẩu.' : null,
                )
              else if (_googleToken != null)
                const Text('Đã xác nhận với Google. Bấm "Xoá vĩnh viễn" để xoá tài khoản.')
              else ...[
                const Text('Để xác nhận, chọn lại tài khoản Google bạn dùng để đăng nhập.'),
                const SizedBox(height: AppSpacing.md),
                // Hộp thoại đo bề rộng nội dung trước khi dựng; nút của Google thì không đo trước được.
                SizedBox(
                  width: double.maxFinite,
                  child: GoogleSignInButton(
                    onToken: (token) => setState(() {
                      _googleToken = token;
                      _error = null;
                    }),
                  ),
                ),
              ],
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    error,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.readable(AppColors.error)),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context, false),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: _deleting || (!_hasPassword && _googleToken == null) ? null : _delete,
          style: FilledButton.styleFrom(backgroundColor: AppColors.errorStrong, foregroundColor: Colors.white),
          child: Text(_deleting ? 'Đang xoá…' : 'Xoá vĩnh viễn'),
        ),
      ],
    );
  }
}
