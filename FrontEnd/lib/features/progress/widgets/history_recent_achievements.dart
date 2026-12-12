import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../achievements/models/achievement.dart';
import '../../achievements/providers/achievement_provider.dart';
import '../../achievements/widgets/achievement_category_icon.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../app/theme/calm_colors.dart';
import 'progress_panel.dart';

/// Ba thành tích mở khoá gần nhất của chính người dùng.
class HistoryRecentAchievements extends StatelessWidget {
  const HistoryRecentAchievements({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AchievementProvider>();

    final calm = CalmColors.of(context);
    return ProgressPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Thành tích gần đây',
                style: AppTypography.ui(
                    size: AppTypography.body,
                    weight: FontWeight.w800,
                    color: calm.textPrimary),
              ),
              TextButton(
                onPressed: () => context.push('/achievements'),
                child: const Text('Xem tất cả'),
              ),
            ],
          ),
          AsyncView<MyAchievements>(
            state: provider.mine,
            compact: true,
            onRetry: provider.loadMyAchievements,
            builder: (context, mine) {
              final recent = mine.recentlyEarned;
              if (recent.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'Chưa mở khoá thành tích nào. Học thêm để nhận huy hiệu đầu tiên!',
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall,
                        color: calm.textSecondary),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in recent.take(3))
                    _AchievementRow(item: item),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.item});

  final UserAchievement item;

  @override
  Widget build(BuildContext context) {
    final achievement = item.achievement;
    final title = achievement.displayName;
    final description = achievement.displayDescription;
    final calm = CalmColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          Icon(achievementCategoryIcon(achievement.category),
              size: 22, color: calm.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall,
                      weight: FontWeight.w800,
                      color: calm.textPrimary),
                ),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                      size: AppTypography.caption, color: calm.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '+${achievement.xpReward} XP',
            style: AppTypography.ui(
                size: AppTypography.caption,
                weight: FontWeight.w800,
                color: calm.textPrimary),
          ),
        ],
      ),
    );
  }
}
