import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../../vocabulary/models/vocabulary.dart';

/// Cuối lượt ôn ở chặng ôn: Yuzu giữa vầng cát (qua chặng thì đóng dấu 合),
/// số câu đúng, qua chặng chưa, từ còn nhầm và lối đưa chúng vào lịch ôn.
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
    this.label = '',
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

  /// "bài 1–4"; rỗng khi không có.
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final verdict = passed
        ? 'Qua chặng ôn. Lộ trình đã đánh dấu chặng này.'
        : 'Cần đúng $required/$total câu để qua chặng. Xem lại các từ dưới đây rồi ôn lượt nữa nhé.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: passed ? YuzuPose.cheer : YuzuPose.sit,
          stamp: passed ? '合' : null,
          height: 220,
          semanticLabel: passed ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
        ),
        DoneHeadline(kicker: label.isEmpty ? 'Chặng ôn' : 'Chặng ôn $label', title: '$correct/$total câu đúng'),
        DoneNote(verdict),
        if (saved.errorOrNull != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text('Chưa lưu được chặng ôn trên máy này.',
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.readable(colors.error))),
          Center(child: CozyTextLink(label: 'Lưu lại', onPressed: onRetrySave)),
        ],
        if (missed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Còn nhầm'),
          const SizedBox(height: 10),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final word in missed)
                CozyPanel(
                  radius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: word.word,
                          style: AppTypography.japaneseBody(color: colors.textPrimary)
                              .copyWith(fontSize: AppTypography.body, fontWeight: FontWeight.w700)),
                      TextSpan(text: ' · ${word.meaning}'),
                    ]),
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _AddToReview(count: missed.length, state: reviewAdd, onAdd: onAddToReview),
        ],
        const SizedBox(height: AppSpacing.xl),
        DoneActions(
          primary: passed ? 'Về lộ trình' : 'Ôn lượt nữa',
          primaryIcon: passed ? CozyIcon.arrowRight : CozyIcon.undo,
          onPrimary: passed ? onDone : onAgain,
          secondary: passed ? 'Ôn lượt nữa' : 'Về lộ trình',
          onSecondary: passed ? onAgain : onDone,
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
    final colors = context.colors;
    if (state.valueOrNull case final added?) {
      return Semantics(
        liveRegion: true,
        child: Row(
          children: [
            LineIcon(CozyIcon.check, size: 20, strokeWidth: 2.6, color: colors.readable(colors.ok)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Đã thêm $added từ vào lịch ôn, gặp lại sau 24 giờ.',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary)),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CozyOutlineButton(
          label: state.isLoading ? 'Đang thêm…' : 'Thêm $count từ vào lịch ôn',
          leadingIcon: CozyIcon.plus,
          height: 48,
          onPressed: state.isLoading ? null : onAdd,
        ),
        if (state.errorOrNull case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(error, style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.readable(colors.error))),
        ],
      ],
    );
  }
}
