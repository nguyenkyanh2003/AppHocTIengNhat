import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../streaks/models/user_streak.dart';

/// Chuỗi ngày, kỷ lục, tổng XP và tiến độ lên cấp trên một tờ giấy: ba con số
/// lớn ngăn bằng đường kẻ mảnh, dưới là thanh lên cấp.
class HistoryStreakCard extends StatelessWidget {
  const HistoryStreakCard({super.key, required this.streak});

  final UserStreak streak;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = VerticalDivider(color: colors.border, width: 1);

    return CozyPanel(
      radius: 22,
      padding: const EdgeInsets.all(AppSpacing.lg + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                _StatItem(value: '${streak.currentStreak}', label: 'Ngày liên tiếp'),
                divider,
                _StatItem(value: '${streak.longestStreak}', label: 'Kỷ lục'),
                divider,
                _StatItem(value: '${streak.totalXP}', label: 'Tổng XP'),
              ],
            ),
          ),
          AppGap.lg,
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text('Cấp ${streak.level}',
                  style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
              Text('Còn ${streak.xpToNextLevel} XP để lên cấp ${streak.level + 1}',
                  style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary)),
            ],
          ),
          AppGap.sm,
          SoftProgressBar(
            value: streak.xpProgress,
            fill: colors.chartXp,
            semanticLabel: 'Tiến độ lên cấp ${streak.level + 1}',
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
          AppGap.xs,
          Text(label,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
        ],
      ),
    );
  }
}
