import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/state/provider_reset_service.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_messenger.dart';
import '../providers/auth_provider.dart';
import 'password_form_field.dart';

/// Hỏi lại rồi xoá vĩnh viễn tài khoản đang đăng nhập.
///
/// Xoá kéo theo mọi dữ liệu học và không lấy lại được, nên hộp thoại nói rõ
/// những gì sẽ mất và bắt nhập lại mật khẩu (server kiểm lại). Bấm ra ngoài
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

/// Hộp thoại nhập lại mật khẩu; trả `true` khi tài khoản đã bị xoá.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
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
    final error = await context.read<AuthProvider>().deleteAccount(_password.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _deleting = false;
      _error = error;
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
              PasswordFormField(
                controller: _password,
                labelText: 'Nhập lại mật khẩu',
                prefixIcon: Icons.lock_outline,
                validator: (value) => (value ?? '').isEmpty ? 'Vui lòng nhập mật khẩu.' : null,
              ),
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
          onPressed: _deleting ? null : _delete,
          style: FilledButton.styleFrom(backgroundColor: AppColors.errorStrong, foregroundColor: Colors.white),
          child: Text(_deleting ? 'Đang xoá…' : 'Xoá vĩnh viễn'),
        ),
      ],
    );
  }
}
