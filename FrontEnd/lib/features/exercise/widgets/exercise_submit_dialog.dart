import 'package:flutter/material.dart';

import '../../../shared/widgets/app_dialog.dart';

/// Hỏi lại khi người học bấm nộp lúc còn câu chưa trả lời.
Future<bool> confirmPartialSubmit(BuildContext context, {required int answered, required int total}) async {
  final submit = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Chưa hoàn thành'),
      content: Text('Bạn mới trả lời $answered/$total câu.\nBạn có muốn nộp bài không?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Tiếp tục')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Nộp bài')),
      ],
    ),
  );
  return submit ?? false;
}

/// Hỏi lại khi người học rời bài đang làm.
///
/// Bài làm chỉ nằm trong state của màn, nên thoát là mất sạch câu đã trả lời.
/// Luồng học bài đã chặn lối thoát như vậy từ trước; bài tập có đồng hồ thì
/// chưa, và đó là chỗ mất dữ liệu đau nhất.
Future<bool> confirmLeaveExercise(BuildContext context, {required int answered}) async {
  final leave = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Thoát bài tập?'),
      content: Text('$answered câu đã trả lời sẽ không được lưu.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Làm tiếp')),
        FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Thoát')),
      ],
    ),
  );
  return leave ?? false;
}
