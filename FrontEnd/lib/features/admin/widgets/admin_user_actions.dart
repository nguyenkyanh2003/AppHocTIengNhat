import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_dialog.dart';
import '../models/admin_user.dart';
import '../providers/admin_users_provider.dart';
import '../utils/admin_format.dart';
import 'admin_detail_row.dart';
import 'admin_feedback.dart';
import 'admin_user_dialogs.dart';
import 'admin_user_status_badge.dart';
import 'send_notification_dialog.dart';

/// Thao tác trên một tài khoản, chọn từ menu của dòng đó.
enum AdminUserAction { view, edit, notify, resetPassword, toggleAdmin, toggleBan, delete }

/// Hộp thoại xem chi tiết một người dùng.
void showAdminUserDetails(BuildContext context, AdminUser user) {
  showAppDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(user.displayName.isEmpty ? 'Chi tiết người dùng' : user.displayName),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDetailRow('Tên đăng nhập', user.username),
            AdminDetailRow('Email', user.email),
            AdminDetailRow('Vai trò', user.isAdmin ? 'Quản trị viên' : 'Người học'),
            AdminDetailRow('Trạng thái', adminUserStatusLabel(user.status)),
            AdminDetailRow('Trình độ', user.level),
            AdminDetailRow('Tổng XP', '${user.totalXp}'),
            AdminDetailRow('Chuỗi ngày', '${user.streak} ngày'),
            AdminDetailRow('Tham gia', adminDate(user.joinedAt)),
            AdminDetailRow('Đăng nhập gần nhất', adminDate(user.lastActiveAt)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
      ],
    ),
  );
}

/// Thực hiện [action] trên [user]; thao tác ghi hỏi lại trước và báo kết quả bằng
/// snackbar. [context] phải nằm dưới [AdminUsersProvider] của màn quản lý người dùng.
Future<void> runAdminUserAction(BuildContext context, AdminUserAction action, AdminUser user) async {
  final users = context.read<AdminUsersProvider>();
  final name = user.displayName;

  Future<void> confirmed({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<String?> Function() write,
    required String done,
    bool danger = false,
  }) async {
    final agreed = await confirmAdminAction(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      danger: danger,
    );
    if (agreed && context.mounted) await runAdminWrite(context, write, done: done);
  }

  switch (action) {
    case AdminUserAction.view:
      showAdminUserDetails(context, user);
    case AdminUserAction.edit:
      await showAdminUserInfoForm(context, user);
    case AdminUserAction.notify:
      await openSendNotificationForm(context, user: user);
    case AdminUserAction.resetPassword:
      await showAdminPasswordForm(context, user);
    case AdminUserAction.toggleAdmin:
      await confirmed(
        title: user.isAdmin ? 'Hạ xuống người học?' : 'Nâng lên quản trị viên?',
        message: user.isAdmin
            ? '"$name" không vào được trang quản trị nữa.'
            : '"$name" sẽ sửa, xoá được mọi nội dung và tài khoản khác.',
        confirmLabel: user.isAdmin ? 'Hạ quyền' : 'Nâng quyền',
        write: () => users.setAdmin(user, !user.isAdmin),
        done: user.isAdmin ? 'Đã hạ quyền $name xuống người học.' : 'Đã nâng quyền $name lên quản trị viên.',
      );
    case AdminUserAction.toggleBan when user.isBanned:
      await runAdminWrite(context, () => users.setBanned(user, false), done: 'Đã mở khoá $name.');
    case AdminUserAction.toggleBan:
      await confirmed(
        title: 'Khoá tài khoản?',
        message: '"$name" không đăng nhập được cho tới khi được mở khoá. Tiến độ học vẫn giữ nguyên.',
        confirmLabel: 'Khoá',
        danger: true,
        write: () => users.setBanned(user, true),
        done: 'Đã khoá $name.',
      );
    case AdminUserAction.delete:
      await confirmed(
        title: 'Xoá tài khoản?',
        message: 'Tài khoản "$name" bị xoá vĩnh viễn và không đăng nhập lại được. '
            'Muốn tạm chặn thì dùng "Khoá tài khoản" — mở khoá được.',
        confirmLabel: 'Xoá',
        danger: true,
        write: () => users.delete(user),
        done: 'Đã xoá $name.',
      );
  }
}
