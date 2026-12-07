import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/async_view.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/daily_quests.dart';
import '../providers/quest_provider.dart';
import 'quest_reward.dart';

/// Thẻ "Nhiệm vụ hôm nay" trên Trang chủ: ba việc nhỏ, chạm một việc để đi
/// làm ngay, xong cả ba thì nhận thưởng ở chân thẻ.
class DailyQuestCard extends StatelessWidget {
  const DailyQuestCard({super.key});

  Future<void> _claim(BuildContext context) async {
    final streak = context.read<StreakProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<QuestProvider>().claim();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    // Tổng XP và vòng mục tiêu đọc từ tóm tắt chuỗi ngày.
    await streak.loadStreak();
  }

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final provider = context.watch<QuestProvider>();
    final state = provider.state;
    // Chưa đăng nhập / chưa bắt đầu tải: không chiếm chỗ trên Trang chủ.
    if (state is ViewIdle<DailyQuests>) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: calm.card,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: calm.cardBorder),
      ),
      padding: AppSpacing.page,
      child: AsyncView<DailyQuests>(
        state: state,
        compact: true,
        onRetry: provider.load,
        builder: (context, quests) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(quests: quests),
            const SizedBox(height: AppSpacing.sm),
            for (final quest in quests.quests) _QuestRow(quest: quest),
            Divider(height: AppSpacing.xl, color: calm.divider),
            QuestReward(
              quests: quests,
              claiming: provider.isClaiming,
              justClaimed: provider.justClaimed,
              onClaim: () => _claim(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.quests});

  final DailyQuests quests;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text('Nhiệm vụ hôm nay',
              style: AppTypography.ui(size: 18, weight: FontWeight.w800, color: calm.textPrimary)),
        ),
        Text(
          '${quests.completedCount}/${quests.quests.length}',
          semanticsLabel: 'Đã xong ${quests.completedCount} trên ${quests.quests.length} nhiệm vụ',
          style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: calm.textSecondary),
        ),
      ],
    );
  }
}

/// Mỗi nhiệm vụ dẫn tới đúng chỗ làm được nó.
const _questRoutes = <String, String>{
  'lesson_items': '/roadmap',
  'lesson_complete': '/roadmap',
  'exercise': '/exercise',
  'review': '/srs',
  'xp_goal': '/streak',
};

const _questIcons = <String, IconData>{
  'lesson_items': Icons.menu_book_outlined,
  'lesson_complete': Icons.flag_outlined,
  'exercise': Icons.edit_note_rounded,
  'review': Icons.style_outlined,
  'xp_goal': Icons.star_outline_rounded,
};

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.quest});

  final DailyQuest quest;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final route = _questRoutes[quest.id];
    final done = quest.completed;

    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: route == null ? null : () => context.push(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? calm.green : calm.accentSoft,
              ),
              child: Icon(
                done ? Icons.check_rounded : _questIcons[quest.id] ?? Icons.flag_outlined,
                size: 20,
                color: done ? calm.onGreen : calm.accent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          quest.title,
                          style: AppTypography.ui(
                            size: 15,
                            weight: FontWeight.w600,
                            color: done ? calm.textSecondary : calm.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${quest.progress}/${quest.goal}',
                        style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: calm.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _QuestBar(value: quest.ratio),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thanh tiến độ mảnh, chạy tới giá trị mới mỗi khi số liệu đổi.
class _QuestBar extends StatelessWidget {
  const _QuestBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return ClipRRect(
      borderRadius: AppRadius.pillAll,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: AppDurations.slow,
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) => LinearProgressIndicator(
          value: animated,
          minHeight: 6,
          backgroundColor: calm.hero,
          valueColor: AlwaysStoppedAnimation(value >= 1 ? calm.green : calm.warm),
        ),
      ),
    );
  }
}
