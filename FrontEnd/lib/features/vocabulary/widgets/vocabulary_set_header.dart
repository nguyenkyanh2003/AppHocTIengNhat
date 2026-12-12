import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/vocabulary_set.dart';

/// Đầu màn một bộ từ vựng: cấp, tên đầy đủ của bộ (không cắt), tiến độ, nút học
/// và nút đánh dấu.
class VocabularySetHeader extends StatelessWidget {
  const VocabularySetHeader({
    super.key,
    required this.set,
    required this.isMarking,
    required this.onStudy,
    required this.onMarkAllLearned,
    required this.onUnmarkAll,
  });

  final VocabularySet set;
  final bool isMarking;
  final VoidCallback onStudy;
  final VoidCallback onMarkAllLearned;
  final VoidCallback onUnmarkAll;

  /// Quá số này thì mỗi từ một đoạn sẽ quá mảnh, dùng thanh liền.
  static const _maxSegments = 30;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = set.isCompleted;
    final progressLabel = 'Đã học ${set.learnedCount} trên ${set.wordCount} từ';

    return CozyPanel(
      radius: 22,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LevelBadge(set.level),
              if (set.section != null) ...[
                AppGap.sm,
                Expanded(child: SectionLabel(set.section!)),
              ] else
                const Spacer(),
              if (done)
                const HankoStamp('済', size: 40)
              else
                Text(
                  '${set.learnedCount}/${set.wordCount}',
                  style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary),
                ),
            ],
          ),
          AppGap.md,
          Semantics(
            header: true,
            child: Text(
              set.displayTitle,
              style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: colors.textPrimary),
            ),
          ),
          AppGap.xs,
          Text(
            done
                ? 'Bạn đã học hết bộ này.'
                : set.learnedCount == 0
                    ? 'Bắt đầu với ${set.wordCount} từ mới'
                    : 'Còn ${set.wordCount - set.learnedCount} từ chưa học',
            style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.textSecondary),
          ),
          AppGap.md,
          if (set.wordCount > 0 && set.wordCount <= _maxSegments)
            SegmentBar(total: set.wordCount, done: set.learnedCount, semanticLabel: progressLabel)
          else
            SoftProgressBar(value: set.progress, semanticLabel: progressLabel),
          AppGap.xl,
          SizedBox(
            width: double.infinity,
            child: CozyPrimaryButton(
              label: done ? 'Ôn lại bằng flashcard' : 'Học bằng flashcard',
              leadingIcon: CozyIcon.cards,
              onPressed: onStudy,
            ),
          ),
          AppGap.md,
          // Một hành động ngược với trạng thái hiện tại, không bao giờ cả hai cạnh nhau.
          // Bỏ đánh dấu từng từ vẫn làm được bằng ô tròn của từ đó.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!done)
                CozyOutlineButton(
                  label: 'Đánh dấu thuộc cả bộ',
                  leadingIcon: CozyIcon.check,
                  height: 44,
                  onPressed: isMarking ? null : onMarkAllLearned,
                )
              else
                TextButton.icon(
                  onPressed: isMarking ? null : onUnmarkAll,
                  style: TextButton.styleFrom(foregroundColor: colors.textSecondary),
                  icon: LineIcon(CozyIcon.undo, size: 18, color: colors.textSecondary),
                  label: const Text('Bỏ đánh dấu cả bộ'),
                ),
              if (isMarking)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: SizedBox.square(
                    dimension: AppSpacing.lg,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
          AppGap.md,
          Text(
            'Mẹo: chạm ô tròn bên phải mỗi từ để đánh dấu hoặc bỏ đánh dấu riêng từ đó.',
            style: AppTypography.ui(size: AppTypography.caption + 1, color: colors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}
