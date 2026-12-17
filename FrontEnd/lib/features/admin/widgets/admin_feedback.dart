import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';

// Cách trang quản trị báo kết quả và hỏi lại trước một thao tác, dùng chung cho
// mọi màn để cùng một việc luôn trông và nói như nhau.

/// Báo kết quả bằng snackbar. Nhận messenger chứ không nhận context: lấy nó
/// trước `await` thì màn đóng giữa chừng vẫn báo được.
void showAdminMessage(ScaffoldMessengerState messenger, String message, {bool success = true}) {
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: success ? AppColors.successStrong : AppColors.errorStrong,
  ));
}

/// Chạy một thao tác ghi của provider (trả `null` khi xong, ngược lại là câu báo
/// lỗi) rồi báo kết quả.
Future<void> runAdminWrite(
  BuildContext context,
  Future<String?> Function() action, {
  required String done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = await action();
  showAdminMessage(messenger, error ?? done, success: error == null);
}

/// Hỏi lại trước một thao tác. [danger] tô đỏ nút xác nhận, cho việc khó hoàn tác.
Future<bool> confirmAdminAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      scrollable: true,
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Huỷ')),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.errorStrong, foregroundColor: Colors.white)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
