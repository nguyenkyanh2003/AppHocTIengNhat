import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/hanviet.dart';

/// Cuối lượt: số câu đúng, các câu sai để xem lại, nút đưa từ sai vào lịch ôn,
/// và nút làm lượt mới.
class HanvietQuizSummary extends StatelessWidget {
  const HanvietQuizSummary({
    super.key,
    required this.correct,
    required this.total,
    required this.missed,
    required this.onRestart,
    this.reviewable = 0,
    this.reviewAdd = const ViewState.idle(),
    this.onAddToReview,
  });

  final int correct;
  final int total;
  final List<HanvietQuestion> missed;
  final VoidCallback onRestart;

  /// Số câu sai đưa được vào lịch ôn (câu bẫy không có thẻ ôn).
  final int reviewable;
  final ViewState<int> reviewAdd;
  final VoidCallback? onAddToReview;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final perfect = missed.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: YuzuMascot(
            size: 120,
            mood: perfect ? YuzuMood.happy : YuzuMood.curious,
            semanticLabel: perfect ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
          ),
        ),
        AppGap.md,
        Text(
          '$correct/$total câu đúng',
          textAlign: TextAlign.center,
          style: AppTypography.heroDisplay(size: 28).copyWith(color: calm.textPrimary),
        ),
        AppGap.xs,
        Text(
          perfect ? 'Âm Hán Việt không lừa được bạn câu nào.' : 'Xem lại mấy từ dưới đây rồi làm thêm một lượt nhé.',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: 15, color: calm.textSecondary, height: 1.4),
        ),
        if (!perfect) ...[
          AppGap.lg,
          for (final question in missed) _MissedRow(question: question),
          if (reviewable > 0 && onAddToReview != null) ...[
            AppGap.sm,
            _AddToReview(count: reviewable, state: reviewAdd, onAdd: onAddToReview!),
          ],
        ],
        AppGap.lg,
        FilledButton.icon(
          onPressed: onRestart,
          style: FilledButton.styleFrom(
            backgroundColor: calm.green,
            foregroundColor: calm.onGreen,
            minimumSize: const Size.fromHeight(52),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          ),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Làm lượt mới'),
        ),
      ],
    );
  }
}

class _MissedRow extends StatelessWidget {
  const _MissedRow({required this.question});

  final HanvietQuestion question;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: AppSpacing.page,
      decoration: BoxDecoration(
        color: question.isTrap ? calm.reminder : calm.card,
        borderRadius: AppRadius.lgAll,
        border: question.isTrap ? null : Border.all(color: calm.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(question.word, style: AppTypography.japaneseDisplay(size: 22, color: calm.textPrimary)),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(question.hanviet,
                    style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: calm.textSecondary, letterSpacing: 0.4)),
              ),
            ],
          ),
          Text(question.explanation, style: AppTypography.ui(size: 14, color: calm.textPrimary, height: 1.45)),
        ],
      ),
    );
  }
}

/// Đưa các từ sai vào lịch ôn — đã thêm thì nói rõ khi nào gặp lại.
class _AddToReview extends StatelessWidget {
  const _AddToReview({required this.count, required this.state, required this.onAdd});

  final int count;
  final ViewState<int> state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);

    if (state.valueOrNull case final added?) {
      return Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.event_available_rounded, color: calm.green, size: 22),
            AppGap.sm,
            Expanded(
              child: Text('Đã thêm $added từ vào lịch ôn. Gặp lại từ ngày mai.',
                  style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: calm.textPrimary, height: 1.4)),
            ),
          ],
        ),
      );
    }

    final loading = state.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: loading ? null : onAdd,
          style: OutlinedButton.styleFrom(
            foregroundColor: calm.textPrimary,
            side: BorderSide(color: calm.cardBorder),
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
            textStyle: AppTypography.ui(size: 15, weight: FontWeight.w700),
          ),
          icon: loading
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.event_repeat_rounded),
          label: Text(count == 1 ? 'Ôn lại từ này trong lịch ôn' : 'Ôn lại $count từ này trong lịch ôn'),
        ),
        if (state.errorOrNull case final error?) ...[
          AppGap.xs,
          Text(error, style: AppTypography.ui(size: 13, color: context.colors.error, height: 1.4)),
        ],
      ],
    );
  }
}
