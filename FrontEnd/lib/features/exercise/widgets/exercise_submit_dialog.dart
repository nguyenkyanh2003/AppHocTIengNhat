import 'package:flutter/material.dart';

import '../../../shared/widgets/app_dialog.dart';

/// Chỉ đóng hộp thoại của bài đang làm khi hết giờ.
class ExerciseDialogs {
  bool _asking = false;
  ModalRoute<Object?>? _active;

  void dismiss() {
    final route = _active;
    if (route != null && route.isCurrent) route.navigator?.pop(false);
  }

  Future<bool> confirmPartialSubmit(BuildContext context, {required int answered, required int total}) =>
      _confirm(context,
          title: 'Chưa hoàn thành',
          message: 'Bạn mới trả lời $answered/$total câu.\nBạn có muốn nộp bài không?',
          cancel: 'Tiếp tục',
          accept: 'Nộp bài');

  Future<bool> confirmLeave(BuildContext context, {required int answered}) => _confirm(context,
      title: 'Thoát bài tập?',
      message: '$answered câu đã trả lời sẽ không được lưu.',
      cancel: 'Làm tiếp',
      accept: 'Thoát');

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String cancel,
    required String accept,
  }) async {
    if (_asking) return false;
    _asking = true;
    try {
      final accepted = await showAppDialog<bool>(
        context: context,
        builder: (dialogContext) {
          _active = ModalRoute.of(dialogContext);
          return AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(cancel)),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(accept)),
            ],
          );
        },
      );
      return accepted ?? false;
    } finally {
      _asking = false;
      _active = null;
    }
  }
}
