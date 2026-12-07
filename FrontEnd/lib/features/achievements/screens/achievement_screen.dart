import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/achievement.dart';
import '../models/achievement_ladder.dart';
import '../providers/achievement_provider.dart';
import '../widgets/achievement_ladder_card.dart';
import '../widgets/achievement_summary.dart';
import '../widgets/achievement_tier_sheet.dart';

/// Thành tích theo nhóm: mỗi nhóm một bậc thang các cấp (7, 14, 30 ngày...)
/// thay vì một danh sách dài từng huy hiệu. Bấm một nhóm để xem từng cấp.
class AchievementScreen extends StatefulWidget {
  const AchievementScreen({super.key});

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen> {
  /// Từ bề rộng này, các nhóm xếp hai cột.
  static const double _twoColumnWidth = 720;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AchievementProvider>().loadMyAchievements();
    });
  }

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<AchievementProvider>().loadMyAchievements();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AchievementProvider>();

    return AppScaffold(
      title: 'Thành tích',
      body: ContentWidthLimit(
        child: AsyncView<MyAchievements>(
          state: provider.mine,
          onRetry: provider.loadMyAchievements,
          isEmpty: (mine) => mine.isEmpty,
          emptyTitle: 'Chưa có thành tích nào',
          emptyIcon: Icons.emoji_events_outlined,
          builder: (context, mine) => RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AchievementSummary(achievements: mine),
                AppGap.lg,
                _LadderGrid(ladders: achievementLadders(mine)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LadderGrid extends StatelessWidget {
  const _LadderGrid({required this.ladders});

  final List<AchievementLadder> ladders;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _AchievementScreenState._twoColumnWidth ? 2 : 1;
        final width = (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final ladder in ladders)
              SizedBox(
                width: width,
                child: AchievementLadderCard(
                  ladder: ladder,
                  onTap: () => showAchievementTierSheet(context, ladder),
                ),
              ),
          ],
        );
      },
    );
  }
}
