import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../streaks/models/user_streak.dart';

/// Chuỗi ngày, kỷ lục, tổng XP và tiến độ lên cấp — khối nền sương, cùng chất
/// liệu với khối chính ở Trang chủ, thay cho dải màu chuyển và chữ trắng.
class HistoryStreakCard extends StatelessWidget {
  const HistoryStreakCard({super.key, required this.streak});

  final UserStreak streak;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final divider = VerticalDivider(color: calm.onHeroMuted.withValues(alpha: 0.4), width: 1);

    return DecoratedBox(
      decoration: BoxDecoration(color: calm.hero, borderRadius: AppRadius.lgAll),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                children: [
                  _StatItem(icon: Icons.local_florist_outlined, value: '${streak.currentStreak}', label: 'Ngày liên tiếp'),
                  divider,
                  _StatItem(icon: Icons.emoji_events_outlined, value: '${streak.longestStreak}', label: 'Kỷ lục'),
                  divider,
                  _StatItem(icon: Icons.star_outline, value: '${streak.totalXP}', label: 'Tổng XP'),
                ],
              ),
            ),
            AppGap.lg,
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text('Level ${streak.level}',
                    style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: calm.onHero)),
                Text('${streak.xpToNextLevel} XP đến level tiếp theo',
                    style: AppTypography.ui(size: AppTypography.caption, color: calm.onHeroMuted)),
              ],
            ),
            AppGap.sm,
            ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: LinearProgressIndicator(
                value: streak.xpProgress,
                minHeight: 8,
                backgroundColor: calm.onHero.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(calm.green),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: calm.onHeroMuted, size: 26),
          AppGap.sm,
          Text(value, style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: calm.onHero)),
          AppGap.xs,
          Text(label,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.caption, color: calm.onHeroMuted)),
        ],
      ),
    );
  }
}
