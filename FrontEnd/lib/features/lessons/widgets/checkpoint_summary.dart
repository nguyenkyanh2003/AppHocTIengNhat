import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../../vocabulary/models/vocabulary.dart';

/// Cuối lượt ôn ở chặng ôn: số câu đúng, qua chặng chưa, từ còn nhầm và lối
/// đưa chúng vào lịch ôn.
class CheckpointSummary extends StatelessWidget {
  const CheckpointSummary({
    super.key,
    required this.correct,
    required this.total,
    required this.required,
    required this.passed,
    required this.saved,
    required this.missed,
    required this.reviewAdd,
    required this.onAddToReview,
    required this.onRetrySave,
    required this.onAgain,
    required this.onDone,
  });

  final int correct;
  final int total;

  /// Số câu đúng cần có để qua chặng.
  final int required;
  final bool passed;
  final ViewState<void> saved;
  final List<Vocabulary> missed;
  final ViewState<int> reviewAdd;
  final VoidCallback onAddToReview;
  final VoidCallback onRetrySave;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final verdict = passed
        ? 'Qua chặng ôn. Lộ trình đã đánh dấu chặng này.'
        : 'Cần đúng $required/$total câu để qua chặng. Xem lại các từ dưới đây rồi ôn lượt nữa nhé.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: YuzuMascot(
            size: 120,
            mood: passed ? YuzuMood.happy : YuzuMood.curious,
            semanticLabel: passed ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
          ),
        ),
        AppGap.md,
        Text('$correct/$total câu đúng',
            textAlign: TextAlign.center,
            style: AppTypography.heroDisplay(size: 28).copyWith(color: calm.textPrimary)),
        AppGap.xs,
        Text(verdict,
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textSecondary, height: 1.4)),
        if (saved.errorOrNull != null) ...[
          AppGap.sm,
          Text('Chưa lưu được chặng ôn trên máy này.',
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.error)),
          TextButton(onPressed: onRetrySave, child: const Text('Lưu lại')),
        ],
        if (missed.isNotEmpty) ...[
          AppGap.lg,
          Text('Còn nhầm', style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: calm.textPrimary)),
          AppGap.sm,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final word in missed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(color: calm.reminder, borderRadius: AppRadius.mdAll),
                  child: Text('${word.word} · ${word.meaning}',
                      style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: calm.textPrimary)),
                ),
            ],
          ),
          AppGap.md,
          _AddToReview(count: missed.length, state: reviewAdd, onAdd: onAddToReview),
        ],
        AppGap.xl,
        FilledButton.icon(
          onPressed: passed ? onDone : onAgain,
          style: FilledButton.styleFrom(
            backgroundColor: calm.green,
            foregroundColor: calm.onGreen,
            minimumSize: const Size.fromHeight(52),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          ),
          icon: Icon(passed ? Icons.route_outlined : Icons.refresh_rounded),
          label: Text(passed ? 'Về lộ trình' : 'Ôn lượt nữa'),
        ),
        AppGap.sm,
        OutlinedButton(
          onPressed: passed ? onAgain : onDone,
          child: Text(passed ? 'Ôn lượt nữa' : 'Về lộ trình'),
        ),
      ],
    );
  }
}

class _AddToReview extends StatelessWidget {
  const _AddToReview({required this.count, required this.state, required this.onAdd});

  final int count;
  final ViewState<int> state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    if (state.valueOrNull case final added?) {
      return Text('Đã thêm $added từ vào lịch ôn, gặp lại sau 24 giờ.',
          style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textSecondary));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: state.isLoading ? null : onAdd,
          icon: const Icon(Icons.event_repeat_outlined),
          label: Text(state.isLoading ? 'Đang thêm…' : 'Thêm $count từ vào lịch ôn'),
        ),
        if (state.errorOrNull case final error?) ...[
          AppGap.xs,
          Text(error, style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.error)),
        ],
      ],
    );
  }
}
