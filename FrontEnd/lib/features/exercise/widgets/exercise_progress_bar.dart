import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/exercise.dart';

/// Đầu màn làm bài: nút rời bài, vị trí câu đang mở, và số câu đã trả lời.
///
/// Hai con số nói hai việc khác nhau — người học có thể đang ở câu 7 mà mới trả
/// lời 3 câu. Phần trăm trước đây nói lại đúng thứ thanh chạy đã vẽ, nên bỏ.
///
/// Nút rời bài nằm ở đây, cùng chỗ với đầu màn học bài (`StudyProgressHeader`):
/// màn làm bài không dựng `AppBar`, nên trước đó trên web và desktop không có
/// lối ra nào ngoài nút Back của trình duyệt.
class ExerciseProgressBar extends StatelessWidget {
  const ExerciseProgressBar({
    super.key,
    required this.exercise,
    required this.userAnswers,
    required this.currentIndex,
    required this.onClose,
    this.correct,
  });

  final Exercise exercise;
  final Map<String, String> userAnswers;

  /// Chỉ số câu đang mở, tính từ 0.
  final int currentIndex;

  final VoidCallback onClose;

  /// Số câu đúng đã chấm ở chế độ Luyện; `null` ở chế độ Thi (chưa chấm gì).
  final int? correct;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final answered = userAnswers.length;
    final total = exercise.questions.length;
    final progress = total > 0 ? answered / total : 0.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      // Viền dưới trải hết cửa sổ, nội dung thì thẳng cột với câu hỏi.
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(onPressed: onClose, tooltip: 'Rời bài tập', icon: const Icon(Icons.close)),
                AppGap.sm,
                Expanded(
                  child: Text('Câu ${currentIndex + 1} / $total', style: textTheme.titleSmall),
                ),
                // `Flexible` để hai con số xuống dòng khi người học phóng cỡ
                // chữ, thay vì đẩy hàng tràn ra khỏi màn.
                Flexible(
                  child: Text(correct == null ? 'Đã trả lời $answered' : 'Đúng $correct / $answered',
                      textAlign: TextAlign.end, style: textTheme.bodySmall),
                ),
              ],
            ),
            AppGap.sm,
            ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: reduceMotion ? Duration.zero : AppDurations.normal,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: colors.surfaceVariant,
                  valueColor: AlwaysStoppedAnimation(colors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
