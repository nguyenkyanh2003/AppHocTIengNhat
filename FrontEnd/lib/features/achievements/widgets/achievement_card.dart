import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/achievement.dart';
import 'achievement_rarity.dart';

/// Một huy hiệu cùng tiến độ, như một nhãn dán trong sổ: đã đạt thì huy hiệu là
/// nhãn tròn viền trắng trên nền màu độ hiếm, còn khoá thì có ổ khoá và thanh
/// tiến độ.
class AchievementCard extends StatelessWidget {
  const AchievementCard({super.key, required this.userAchievement});

  final UserAchievement userAchievement;

  @override
  Widget build(BuildContext context) {
    final item = userAchievement;
    final achievement = item.achievement;
    final done = item.isCompleted;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        color: done ? null : context.colors.surfaceVariant,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BadgeIcon(item: item),
            AppGap.lg,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.displayName,
                    style: AppTypography.ui(
                      size: AppTypography.body,
                      weight: FontWeight.w800,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  AppGap.xs,
                  Text(
                    achievement.displayDescription,
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  AppGap.sm,
                  if (done)
                    _EarnedLine(item: item)
                  else
                    _ProgressLine(item: item),
                  AppGap.sm,
                  AchievementRarityChip(achievement.rarity),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({required this.item});

  final UserAchievement item;

  @override
  Widget build(BuildContext context) {
    final done = item.isCompleted;
    final colors = context.colors;
    final hue = achievementRarityFill(item.achievement.rarity).first;

    // Đã đạt: nhãn dán tròn, viền trắng ngà như được bóc dán lên trang.
    return Container(
      width: 60,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done
            ? Color.alphaBlend(hue.withValues(alpha: 0.22), colors.surface)
            : colors.surfaceVariant,
        shape: BoxShape.circle,
        border: Border.all(
            color: done ? colors.surface : colors.border, width: done ? 4 : 1),
        boxShadow: done
            ? [
                BoxShadow(
                    color: colors.textPrimary.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2))
              ]
            : null,
      ),
      child: done
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.achievement.icon,
                style: const TextStyle(fontSize: AppTypography.display),
              ),
            )
          : LineIcon(CozyIcon.lock, color: colors.textSecondary),
    );
  }
}

class _EarnedLine extends StatelessWidget {
  const _EarnedLine({required this.item});

  final UserAchievement item;

  @override
  Widget build(BuildContext context) {
    final earnedAt = item.earnedAt;
    final parts = [
      'Hoàn thành',
      '+${item.achievement.xpReward} XP',
      if (earnedAt != null) DateFormat('dd/MM/yyyy').format(earnedAt),
    ];

    return Row(
      children: [
        LineIcon(CozyIcon.check,
            color: context.colors.readable(AppColors.success), size: 16),
        AppGap.xs,
        Expanded(
          child: Text(
            parts.join(' • '),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: context.colors.readable(AppColors.success),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.item});

  final UserAchievement item;

  @override
  Widget build(BuildContext context) {
    final achievement = item.achievement;
    final style = TextStyle(
      fontSize: AppTypography.caption,
      color: context.colors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SoftProgressBar(
          value: item.completionRatio,
          fill: context.colors.primary,
          height: 6,
          semanticLabel:
              'Tiến độ ${item.progress}/${achievement.requirementValue}',
        ),
        AppGap.xs,
        Text(
          item.isReadyToClaim
              ? 'Đã đủ điều kiện, sẽ nhận ở lần học tiếp theo'
              : '${item.progress}/${achievement.requirementValue} • +${achievement.xpReward} XP',
          style: style,
        ),
      ],
    );
  }
}
