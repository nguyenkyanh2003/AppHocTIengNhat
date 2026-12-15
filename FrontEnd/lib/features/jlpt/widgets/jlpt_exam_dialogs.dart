import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';

/// Hỏi lại khi rời bài thi đang làm.
///
/// Bài làm đã lưu nháp nên rời đi không mất, nhưng người thi cần biết điều đó
/// và biết đồng hồ dừng ở chỗ họ rời đi.
Future<bool> confirmLeaveJlptExam(BuildContext context, {required int answered}) async {
  final leave = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Tạm rời bài thi?'),
      content: Text('$answered câu đã chọn được lưu trên máy này. '
          'Mở lại đề này là làm tiếp, đồng hồ chạy tiếp từ chỗ bạn dừng.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Làm tiếp')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Tạm rời')),
      ],
    ),
  );
  return leave ?? false;
}

/// Hỏi lại khi nộp lúc còn câu bỏ trống.
Future<bool> confirmSubmitJlptExam(BuildContext context, {required int answered, required int total}) async {
  final submit = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Còn câu chưa làm'),
      content: Text('Bạn đã chọn $answered/$total câu. Câu bỏ trống được tính là sai.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Làm tiếp')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Nộp bài')),
      ],
    ),
  );
  return submit ?? false;
}

/// Bảng số câu của đề: câu đã chọn đáp án tô đặc, câu chưa làm chỉ có viền.
/// Chạm một số là đóng bảng và nhảy tới câu đó.
Future<void> showJlptQuestionGrid(
  BuildContext context, {
  required List<String> keys,
  required Set<String> answered,
  required ValueChanged<int> onJump,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Đã làm ${answered.length}/${keys.length} câu', style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < keys.length; i++)
                      _QuestionNumber(
                        number: i + 1,
                        done: answered.contains(keys[i]),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          onJump(i);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuestionNumber extends StatelessWidget {
  const _QuestionNumber({required this.number, required this.done, required this.onTap});

  final int number;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Câu $number, ${done ? 'đã chọn đáp án' : 'chưa làm'}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: done ? colors.action : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: done ? colors.action : colors.border, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Text(
                '$number',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: done ? colors.onAction : colors.textPrimary,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
