import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/achievement_ladder.dart';
import 'achievement_card.dart';

/// Mở danh sách từng cấp của một nhóm: tên, điều kiện, phần thưởng, ngày đạt.
Future<void> showAchievementTierSheet(BuildContext context, AchievementLadder ladder) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AchievementTierSheet(ladder: ladder),
  );
}

class AchievementTierSheet extends StatelessWidget {
  const AchievementTierSheet({super.key, required this.ladder});

  final AchievementLadder ladder;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
        children: [
          Text(
            ladder.label,
            style: AppTypography.heroDisplay(size: AppTypography.title, color: context.colors.textPrimary),
          ),
          AppGap.xs,
          Text(
            'Đã đạt ${ladder.level} trên ${ladder.tiers.length} bậc',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.textSecondary),
          ),
          AppGap.lg,
          for (final tier in ladder.tiers) AchievementCard(userAchievement: tier),
        ],
      ),
    );
  }
}
