import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';

/// Thanh dưới của bài thi: đã làm bao nhiêu câu (chạm để mở bảng số câu) và nút nộp.
///
/// Nộp rồi thì nút chính mở lại bảng kết quả, không đứng chết ở chữ "Đã nộp".
class JlptExamBottomBar extends StatelessWidget {
  const JlptExamBottomBar({
    super.key,
    required this.answered,
    required this.total,
    required this.submitted,
    required this.submitting,
    required this.timeUp,
    required this.onOpenGrid,
    required this.onSubmit,
    required this.onShowResult,
  });

  final int answered;
  final int total;
  final bool submitted;
  final bool submitting;
  final bool timeUp;
  final VoidCallback onOpenGrid;
  final VoidCallback onSubmit;
  final VoidCallback onShowResult;

  @override
  Widget build(BuildContext context) {
    final action = switch ((submitted, timeUp, answered)) {
      (true, _, _) => 'Xem kết quả',
      (_, true, 0) => 'Làm lại từ đầu',
      (_, true, _) => 'Hết giờ · Nộp bài',
      _ => 'Nộp bài',
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
        child: Row(
          children: [
            Tooltip(
              message: 'Bảng số câu: đã làm $answered trên $total câu',
              child: CozyOutlineButton(
                label: '$answered/$total',
                leadingIcon: CozyIcon.grid,
                height: 50,
                fontSize: AppTypography.body,
                onPressed: onOpenGrid,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: CozyPrimaryButton(
                label: action,
                height: 50,
                fontSize: AppTypography.body,
                busy: submitting,
                onPressed: submitted ? onShowResult : onSubmit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
