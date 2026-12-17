import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_dialog.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/admin_user.dart';
import '../providers/admin_users_provider.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';
import 'admin_level_field.dart';

// Hai form trên một tài khoản. [context] phải nằm dưới [AdminUsersProvider] của
// màn quản lý người dùng.

/// Sửa họ tên, email và trình độ của [user].
Future<void> showAdminUserInfoForm(BuildContext context, AdminUser user) {
  final users = context.read<AdminUsersProvider>();
  return _showForm(
    context,
    done: 'Đã cập nhật ${user.displayName}.',
    builder: (_) => _UserInfoDialog(user: user, users: users),
  );
}

/// Đặt mật khẩu mới cho [user] khi họ không tự khôi phục được.
Future<void> showAdminPasswordForm(BuildContext context, AdminUser user) {
  final users = context.read<AdminUsersProvider>();
  return _showForm(
    context,
    done: 'Đã đặt lại mật khẩu cho ${user.displayName}.',
    builder: (_) => _PasswordDialog(user: user, users: users),
  );
}

Future<void> _showForm(BuildContext context, {required String done, required WidgetBuilder builder}) async {
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showAppDialog<bool>(context: context, dismissOnBarrierTap: false, builder: builder);
  if (saved ?? false) showAdminMessage(messenger, done);
}

class _UserInfoDialog extends StatefulWidget {
  const _UserInfoDialog({required this.user, required this.users});

  final AdminUser user;
  final AdminUsersProvider users;

  @override
  State<_UserInfoDialog> createState() => _UserInfoDialogState();
}

class _UserInfoDialogState extends State<_UserInfoDialog> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  late String _level = kJlptLevels.contains(widget.user.level) ? widget.user.level : kJlptLevels.first;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminFormDialog(
      title: 'Sửa thông tin',
      onSubmit: () => widget.users.updateInfo(
        widget.user,
        name: _name.text.trim(),
        email: _email.text.trim(),
        level: _level,
      ),
      children: [
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Họ tên'),
          validator: adminRequired,
        ),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
          validator: adminRequired,
        ),
        AdminLevelField(label: 'Trình độ', value: _level, onChanged: (level) => _level = level),
      ],
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.user, required this.users});

  final AdminUser user;
  final AdminUsersProvider users;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminFormDialog(
      title: 'Đặt lại mật khẩu',
      submitLabel: 'Đặt lại',
      onSubmit: () => widget.users.resetPassword(widget.user, _password.text),
      children: [
        Text('"${widget.user.displayName}" bị đăng xuất khỏi mọi thiết bị và phải đăng nhập bằng mật khẩu mới.'),
        // Hiện rõ chữ: quản trị viên phải đọc lại mật khẩu này cho người dùng.
        TextFormField(
          controller: _password,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Mật khẩu mới', helperText: 'Ít nhất 8 ký tự'),
          validator: (value) => (value ?? '').length < 8 ? 'Mật khẩu phải có ít nhất 8 ký tự' : null,
        ),
      ],
    );
  }
}
