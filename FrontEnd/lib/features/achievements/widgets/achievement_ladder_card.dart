import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/achievement_ladder.dart';
import 'achievement_rarity.dart';

/// Một nhóm huy hiệu như một bậc thang: huy chương của cấp cao nhất đã đạt,
/// dãy vạch các cấp và tiến độ tới cấp kế tiếp. Bấm để xem từng cấp.
class AchievementLadderCard extends StatelessWidget {
  const AchievementLadderCard({super.key, required this.ladder, required this.onTap});

  final AchievementLadder ladder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.page,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AchievementMedal(ladder: ladder),
              AppGap.lg,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ladder.label,
                            style: TextStyle(
                              fontSize: AppTypography.subtitle,
                              fontWeight: FontWeight.bold,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, color: colors.textSecondary),
                      ],
                    ),
                    AppGap.xs,
                    _TierSteps(ladder: ladder),
                    AppGap.md,
                    _NextGoal(ladder: ladder),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Huy chương tròn của nhóm, kèm số cấp. Chưa đạt cấp nào thì mờ, như nhãn dán
/// chưa bóc.
class AchievementMedal extends StatelessWidget {
  const AchievementMedal({super.key, required this.ladder, this.size = 64});

  final AchievementLadder ladder;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final best = ladder.best;
    final hue = best == null ? null : achievementRarityFill(best.achievement.rarity).first;
    final level = ladder.level;

    return SizedBox(
      width: size,
      height: size + AppSpacing.sm,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hue == null
                  ? colors.surfaceVariant
                  : Color.alphaBlend(hue.withValues(alpha: 0.18), colors.surface),
              border: Border.all(
                color: hue ?? colors.border,
                width: hue == null ? 1.5 : 3,
              ),
            ),
            child: Opacity(
              opacity: hue == null ? 0.4 : 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(ladder.icon, style: TextStyle(fontSize: size * 0.42)),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 1),
              decoration: BoxDecoration(
                color: hue ?? colors.surfaceVariant,
                borderRadius: AppRadius.pillAll,
                border: Border.all(color: colors.surface, width: 2),
              ),
              child: Text(
                level == 0 ? 'Chưa mở' : 'Cấp $level',
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  fontWeight: FontWeight.bold,
                  color: hue == null ? colors.textSecondary : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mỗi cấp một chấm, chấm đặc là cấp đã đạt — khác hẳn thanh tiến độ bên dưới
/// để không đọc nhầm thành hai thanh.
class _TierSteps extends StatelessWidget {
  const _TierSteps({required this.ladder});

  final AchievementLadder ladder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = ladder.tiers.length;

    return Semantics(
      label: 'Đã đạt ${ladder.level} trên $total cấp',
      excludeSemantics: true,
      // Wrap chứ không Row: chữ phóng to trên máy hẹp thì "N/M cấp" xuống dòng.
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tier in ladder.tiers)
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tier.isCompleted ? colors.primary : null,
                border: Border.all(
                  color: tier.isCompleted ? colors.primary : colors.textSecondary,
                  width: 1.5,
                ),
              ),
            ),
          Text(
            '${ladder.level}/$total cấp',
            style: TextStyle(fontSize: AppTypography.caption, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Cấp kế tiếp và còn bao xa; đạt hết thì nói rõ.
class _NextGoal extends StatelessWidget {
  const _NextGoal({required this.ladder});

  final AchievementLadder ladder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final next = ladder.next;
    final caption = TextStyle(fontSize: AppTypography.caption, color: colors.textSecondary);

    if (next == null) {
      final success = colors.readable(AppColors.success);
      return Row(
        children: [
          Icon(Icons.check_circle, size: 16, color: success),
          AppGap.xs,
          Expanded(
            child: Text(
              'Đã đạt mọi cấp',
              style: caption.copyWith(color: success, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    final achievement = next.achievement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tiếp theo: ${achievement.displayDescription}',
          style: TextStyle(fontSize: AppTypography.bodySmall, color: colors.textPrimary),
        ),
        AppGap.sm,
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: next.completionRatio,
            minHeight: 8,
            backgroundColor: colors.border,
            valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
          ),
        ),
        AppGap.xs,
        Text(
          next.isReadyToClaim
              ? 'Đã đủ điều kiện, sẽ nhận ở lần học tiếp theo'
              : '${next.progress}/${achievement.requirementValue} • +${achievement.xpReward} XP',
          style: caption,
        ),
      ],
    );
  }
}
