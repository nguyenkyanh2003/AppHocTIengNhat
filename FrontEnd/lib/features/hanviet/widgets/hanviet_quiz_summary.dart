import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/hanviet.dart';

/// Cuối lượt: Yuzu giữa vầng cát, số câu đúng, các câu sai để xem lại (câu bẫy
/// viền màu đất), nút đưa từ sai vào lịch ôn và hai lối đi tiếp.
class HanvietQuizSummary extends StatelessWidget {
  const HanvietQuizSummary({
    super.key,
    required this.correct,
    required this.total,
    required this.missed,
    required this.onRestart,
    this.level,
    this.onDone,
    this.reviewable = 0,
    this.reviewAdd = const ViewState.idle(),
    this.onAddToReview,
  });

  final int correct;
  final int total;
  final List<HanvietQuestion> missed;
  final VoidCallback onRestart;
  final String? level;
  final VoidCallback? onDone;

  /// Số câu sai đưa được vào lịch ôn (câu bẫy không có thẻ ôn).
  final int reviewable;
  final ViewState<int> reviewAdd;
  final VoidCallback? onAddToReview;

  @override
  Widget build(BuildContext context) {
    final perfect = missed.isEmpty;
    final traps = missed.where((question) => question.isTrap).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: perfect ? YuzuPose.cheer : YuzuPose.sit,
          stamp: perfect ? '橋' : null,
          height: 220,
          semanticLabel: perfect ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
        ),
        DoneHeadline(
            kicker: level == null ? 'Cầu Hán Việt' : 'Cầu Hán Việt · $level', title: '$correct/$total câu đúng'),
        DoneNote(perfect
            ? 'Âm Hán Việt không lừa được bạn câu nào.'
            : traps > 0
                ? 'Có $traps câu bẫy — nghĩa Hán Việt quen tai nhưng tiếng Nhật dùng khác.'
                : 'Xem lại mấy từ dưới đây rồi làm thêm một lượt nhé.'),
        if (!perfect) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Cần xem lại'),
          const SizedBox(height: 10),
          for (final question in missed) _MissedRow(question: question),
          if (reviewable > 0 && onAddToReview != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _AddToReview(count: reviewable, state: reviewAdd, onAdd: onAddToReview!),
          ],
        ],
        const SizedBox(height: AppSpacing.xl),
        DoneActions(
          primary: 'Làm lượt mới',
          primaryIcon: CozyIcon.undo,
          onPrimary: onRestart,
          secondary: onDone == null ? null : 'Xong',
          onSecondary: onDone,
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
    final colors = context.colors;
    final trap = question.isTrap;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CozyPanel(
        radius: 18,
        borderColor: trap ? colors.clay : null,
        borderWidth: trap ? 1.5 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(question.word,
                    style: AppTypography.japaneseDisplay(size: 24, weight: FontWeight.w700, color: colors.textPrimary)),
                HanVietTag(question.hanviet, size: 12),
                if (trap) const SoftPill('Bẫy', outlined: true),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(question.explanation, style: AppTypography.ui(size: 14, color: colors.textPrimary, height: 1.5)),
          ],
        ),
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
    final colors = context.colors;

    if (state.valueOrNull case final added?) {
      return Semantics(
        liveRegion: true,
        child: Row(
          children: [
            LineIcon(CozyIcon.check, size: 20, strokeWidth: 2.6, color: colors.readable(colors.ok)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Đã thêm $added từ vào lịch ôn. Gặp lại từ ngày mai.',
                  style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: colors.textPrimary, height: 1.4)),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CozyOutlineButton(
          label: count == 1 ? 'Ôn lại từ này trong lịch ôn' : 'Ôn lại $count từ này trong lịch ôn',
          leadingIcon: CozyIcon.plus,
          height: 48,
          onPressed: state.isLoading ? null : onAdd,
        ),
        if (state.errorOrNull case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(error, style: AppTypography.ui(size: 13, color: colors.readable(colors.error), height: 1.4)),
        ],
      ],
    );
  }
}
