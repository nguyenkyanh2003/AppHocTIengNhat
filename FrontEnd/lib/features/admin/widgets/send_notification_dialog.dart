import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_dialog.dart';
import '../../notifications/models/notification.dart';
import '../models/admin_user.dart';
import '../providers/admin_users_provider.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';

/// Gửi một thông báo; trả thông báo lỗi để form hiện, `null` khi đã gửi.
typedef SendNotification = Future<String?> Function(
    String title, String message, NotificationType type);

/// Giới hạn khớp với schema backend (`notification.schema.js`).
const _titleMax = 120;
const _messageMax = 2000;

/// Mở form gửi thông báo từ màn Quản lý người dùng rồi báo kết quả bằng
/// snackbar. [user] `null` là gửi cho mọi người học. [context] phải nằm dưới
/// [AdminUsersProvider] của màn.
Future<void> openSendNotificationForm(BuildContext context, {AdminUser? user}) async {
  final users = context.read<AdminUsersProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final name = user == null ? null : [user.displayName, user.email].firstWhere(
        (value) => value.isNotEmpty,
        orElse: () => 'người dùng này',
      );

  var sent = 0;
  final done = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => SendNotificationDialog(
      recipientName: name,
      onSend: (title, message, type) async {
        final result = await users.sendNotification(user: user, title: title, message: message, type: type);
        sent = result.valueOrNull ?? 0;
        return result.errorOrNull;
      },
    ),
  );
  if (done ?? false) {
    showAdminMessage(messenger, user == null ? 'Đã gửi thông báo cho $sent người học.' : 'Đã gửi thông báo cho $name.');
  }
}

/// Form gửi thông báo: tiêu đề, nội dung, loại. Đóng với kết quả `true` khi
/// gửi xong; lỗi thì hiện ngay trong form và giữ nguyên nội dung đã nhập.
class SendNotificationDialog extends StatefulWidget {
  const SendNotificationDialog({super.key, required this.onSend, this.recipientName});

  final SendNotification onSend;

  /// `null` nghĩa là gửi cho mọi người học.
  final String? recipientName;

  @override
  State<SendNotificationDialog> createState() => _SendNotificationDialogState();
}

class _SendNotificationDialogState extends State<SendNotificationDialog> {
  final _title = TextEditingController();
  final _message = TextEditingController();
  NotificationType _type = NotificationType.system;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  static String? Function(String?) _required(String message) =>
      (value) => value == null || value.trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) {
    final recipient = widget.recipientName;
    return AdminFormDialog(
      title: 'Gửi thông báo',
      submitLabel: 'Gửi',
      onSubmit: () => widget.onSend(_title.text.trim(), _message.text.trim(), _type),
      children: [
        Text(
          recipient == null ? 'Gửi tới: tất cả người học' : 'Gửi tới: $recipient',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        TextFormField(
          controller: _title,
          maxLength: _titleMax,
          decoration: const InputDecoration(labelText: 'Tiêu đề'),
          validator: _required('Vui lòng nhập tiêu đề.'),
        ),
        TextFormField(
          controller: _message,
          minLines: 3,
          maxLines: 6,
          maxLength: _messageMax,
          decoration: const InputDecoration(labelText: 'Nội dung', alignLabelWithHint: true),
          validator: _required('Vui lòng nhập nội dung.'),
        ),
        DropdownButtonFormField<NotificationType>(
          style: Theme.of(context).textTheme.bodyLarge,
          value: _type,
          decoration: const InputDecoration(labelText: 'Loại'),
          items: [
            for (final type in NotificationType.sendable) DropdownMenuItem(value: type, child: Text(type.label)),
          ],
          onChanged: (type) => _type = type ?? _type,
        ),
      ],
    );
  }
}
