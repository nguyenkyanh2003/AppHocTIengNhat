import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../app/theme/app_typography.dart';
import '../models/user_streak.dart';

/// Cấp độ, tổng XP và phần còn thiếu để lên cấp.
class XpLevelCard extends StatelessWidget {
  const XpLevelCard({super.key, required this.streak});

  final UserStreak streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CozyPanel(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 級 (cấp) cùng kiểu ký hiệu chữ Hán với 続 của chuỗi ngày.
              ExcludeSemantics(
                child: Text('級',
                    textScaler: TextScaler.noScaling,
                    style: AppTypography.japaneseDisplay(
                        size: AppTypography.title,
                        weight: FontWeight.w700,
                        color: context.colors.readable(context.colors.clay))),
              ),
              AppGap.sm,
              Expanded(child: Text('Cấp ${streak.level}', style: theme.textTheme.titleMedium)),
              Text(
                '${streak.totalXP} XP',
                style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: context.colors.textPrimary),
              ),
            ],
          ),
          AppGap.sm,
          SoftProgressBar(value: streak.xpProgress, fill: context.colors.chartXp, semanticLabel: 'Tiến độ lên cấp'),
          AppGap.xs,
          Text('Còn ${streak.xpToNextLevel} XP để lên cấp ${streak.level + 1}.', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
