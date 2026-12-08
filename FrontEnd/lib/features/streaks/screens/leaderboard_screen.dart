import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/streak_provider.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../widgets/leaderboard_item.dart';
import '../widgets/leaderboard_user_rank_card.dart';
import '../../../shared/widgets/async_view.dart';
import '../models/leaderboard.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({Key? key}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String _selectedPeriod = 'all';

  final Map<String, String> _periods = {
    'all': 'Tất cả',
    'month': 'Tháng này',
    'week': 'Tuần này',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadLeaderboard();
    });
  }

  Future<void> _loadLeaderboard() async {
    final provider = Provider.of<StreakProvider>(context, listen: false);
    await provider.loadLeaderboard(period: _selectedPeriod);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Bảng xếp hạng',
      body: ContentWidthLimit(
        child: Consumer<StreakProvider>(
          builder: (context, provider, child) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
                child: CozySegmentTabs<String>(
                  expand: true,
                  semanticLabel: 'Khoảng thời gian',
                  options: [for (final entry in _periods.entries) (entry.key, entry.value)],
                  selected: _selectedPeriod,
                  onChanged: (value) {
                    if (value == _selectedPeriod) return;
                    setState(() => _selectedPeriod = value);
                    _loadLeaderboard();
                  },
                ),
              ),
              Expanded(
                child: _board(provider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _board(StreakProvider provider) {
    return AsyncView<Leaderboard>(
      state: provider.leaderboard,
      onRetry: _loadLeaderboard,
      isEmpty: (board) => board.entries.isEmpty,
      emptyTitle: 'Chưa có dữ liệu bảng xếp hạng',
      emptyIcon: Icons.leaderboard_outlined,
      builder: (context, board) => RefreshIndicator(
        onRefresh: _loadLeaderboard,
        child: Column(
          children: [
            if (board.userRank case final rank?) LeaderboardUserRankCard(rank: rank),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: board.entries.length,
                itemBuilder: (context, index) => LeaderboardItem(entry: board.entries[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
