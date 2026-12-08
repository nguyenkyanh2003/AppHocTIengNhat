import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_controls.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../models/lesson_study_step.dart';

/// Đầu màn học: nút đóng, thanh tiến độ chia đoạn theo bước, tên bước và số
/// phần còn lại.
///
/// Mỗi đoạn là một bước thật của bài, nên người học thấy còn bao nhiêu việc
/// nhỏ chứ không phải một con số phần trăm trừu tượng. Bước xong màu sage, bước
/// đang làm màu cát.
class StudyProgressHeader extends StatelessWidget {
  const StudyProgressHeader({
    super.key,
    required this.steps,
    required this.index,
    required this.onClose,
  });

  final List<StudyStep> steps;
  final int index;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final step = steps[index];
    // Bước "Hoàn thành" không phải một phần phải làm.
    final left = steps.skip(index + 1).where((s) => s.kind != StudyStepKind.finish).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CozyIconButton(
                icon: CozyIcon.close,
                tooltip: 'Rời bài học',
                iconSize: 22,
                color: colors.textSecondary,
                onPressed: onClose,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  label: 'Tiến độ bài: bước ${index + 1} trên ${steps.length}',
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var i = 0; i < steps.length; i++) ...[
                          if (i > 0) const SizedBox(width: 3),
                          Expanded(
                            child: AnimatedContainer(
                              duration: reduceMotion ? Duration.zero : AppDurations.slow,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i < index
                                    ? AppColors.progress
                                    : i == index
                                        ? colors.sand
                                        : colors.border,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10, top: AppSpacing.xs),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                Text(step.title,
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                if (step.kind != StudyStepKind.finish)
                  Text(left == 0 ? 'Phần cuối' : '$left phần nữa',
                      style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
