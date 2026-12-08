import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../providers/streak_provider.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/freeze_card.dart';
import '../widgets/streak_hero_card.dart';
import '../widgets/streak_settings_sheet.dart';
import '../widgets/xp_history_card.dart';
import '../widgets/xp_level_card.dart';
import '../../../shared/widgets/async_view.dart';
import '../models/user_streak.dart';

/// Chuỗi ngày, mục tiêu hôm nay, băng bảo vệ, cấp độ và lịch sử XP.
class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  @override
  void initState() {
    super.initState();
    // Tải sau frame đầu: provider báo listener ngay khi bắt đầu tải, và báo
    // giữa lúc cây đang dựng là lỗi "setState() called during build".
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() async {
    final streak = context.read<StreakProvider>();
    await Future.wait(
        [streak.loadStreak(), streak.loadXPHistory(), streak.loadSettings()]);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Chuỗi ngày & XP',
      actions: [
        IconButton(
          icon: const Icon(Icons.calendar_month_outlined),
          tooltip: 'Lịch học',
          onPressed: () => context.push('/streak/calendar'),
        ),
        IconButton(
          icon: const Icon(Icons.tune),
          tooltip: 'Mục tiêu & nhắc học',
          onPressed: () => showStreakSettingsSheet(context),
        ),
        IconButton(
          icon: const Icon(Icons.emoji_events_outlined),
          tooltip: 'Thành tích',
          onPressed: () => context.push('/achievements'),
        ),
        IconButton(
          icon: const Icon(Icons.leaderboard_outlined),
          tooltip: 'Bảng xếp hạng',
          onPressed: () => context.push('/leaderboard'),
        ),
      ],
      body: ContentWidthLimit(
        maxWidth: AppContentWidth.reading,
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: Consumer<StreakProvider>(
            builder: (context, provider, _) {
              final streak = provider.currentStreak;
              if (streak == null) {
                return provider.streakState is ViewFailure
                    ? _LoadError(onRetry: _loadData)
                    : const Center(child: CircularProgressIndicator());
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppSpacing.page,
                children: [
                  StreakHeroCard(streak: streak),
                  AppGap.md,
                  DailyGoalCard(
                    goal: streak.dailyGoal,
                    onEdit: () => showStreakSettingsSheet(context),
                  ),
                  AppGap.md,
                  FreezeCard(streak: streak),
                  AppGap.md,
                  CozyOutlineButton(
                    label: 'Xem lịch học',
                    height: 48,
                    onPressed: () => context.push('/streak/calendar'),
                  ),
                  AppGap.md,
                  XpLevelCard(streak: streak),
                  AppGap.md,
                  AsyncView<List<XPHistory>>(
                    state: provider.xpHistoryState,
                    compact: true,
                    onRetry: provider.loadXPHistory,
                    builder: (context, history) =>
                        XpHistoryCard(history: history),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final Future<void> Function() onRetry;

  /// Vẫn cuộn được để kéo xuống tải lại như khi có dữ liệu.
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: ErrorStateView(
              message: 'Không tải được dữ liệu chuỗi ngày.',
              onRetry: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
