import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/hub_tile.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/dashboard.dart';
import '../providers/progress_provider.dart';
import '../widgets/progress_breakdown_charts.dart';
import '../widgets/progress_day_labels.dart';
import '../widgets/progress_forecast_card.dart';
import '../widgets/progress_heatmap_calendar.dart';
import '../widgets/progress_jlpt_card.dart';
import '../widgets/progress_stats_overview.dart';
import '../widgets/progress_timeline_chart.dart';
import '../widgets/progress_week_xp_card.dart';

class ProgressDashboardScreen extends StatefulWidget {
  const ProgressDashboardScreen({super.key});

  @override
  State<ProgressDashboardScreen> createState() =>
      _ProgressDashboardScreenState();
}

class _ProgressDashboardScreenState extends State<ProgressDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProgressProvider>().loadDashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProgressProvider>();
    final colors = context.colors;
    final stats = provider.stats;
    final week = stats?.weekXp;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            ContentWidthLimit(
              maxWidth: AppContentWidth.dashboard,
              // Đích đến chính trên thanh điều hướng: tiêu đề lớn, không nút quay lại.
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('Tiến độ',
                            style: AppTypography.ui(size: 28, weight: FontWeight.w800, color: colors.textPrimary)),
                      ),
                    ),
                    if (week != null)
                      Text('${dayMonth(week.days.first.date)} – ${dayMonth(week.days.last.date)}',
                          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                    CozyIconButton(
                      icon: CozyIcon.target,
                      tooltip: 'Cột mốc học tập',
                      onPressed: () => context.push('/goals'),
                    ),
                  ],
                ),
              ),
            ),
            // `ContentPane` nằm **trong** vùng cuộn nên thanh cuộn ở mép ngoài.
            Expanded(
              child: AsyncView<ProgressDashboard>(
                state: provider.dashboard,
                onRetry: provider.loadDashboardData,
                builder: (context, _) => RefreshIndicator(
                  onRefresh: provider.loadDashboardData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ContentPane(
                      maxWidth: AppContentWidth.dashboard,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (week != null) ...[
                            WeekXpCard(week: week),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          ProgressStatsOverview(provider: provider),
                          const SizedBox(height: AppSpacing.md),
                          const _ProgressLinks(),
                          const SizedBox(height: AppSpacing.md),
                          if (stats?.reviewForecast case final forecast?) ...[
                            ReviewForecastCard(forecast: forecast),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (stats != null) LatestJlptCard(result: stats.latestJlpt),
                          const SizedBox(height: AppSpacing.xl),
                          ProgressTimelineChart(provider: provider),
                          const SizedBox(height: AppSpacing.xl),
                          ProgressBreakdownCharts(provider: provider),
                          const SizedBox(height: AppSpacing.xl),
                          ProgressHeatmapCalendar(provider: provider),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lối vào hai màn xem sâu hơn từ trang Tiến độ.
class _ProgressLinks extends StatelessWidget {
  const _ProgressLinks();

  @override
  Widget build(BuildContext context) {
    return CozyPanel(
      radius: 18,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          HubListRow(
            label: 'Lịch sử học',
            subtitle: 'Hoạt động và XP theo ngày',
            icon: Icons.history,
            lineIcon: CozyIcon.cards,
            onTap: () => context.push('/learning-history'),
          ),
          HubListRow(
            label: 'Thống kê chi tiết',
            subtitle: 'Số liệu theo kỳ và trình độ',
            icon: Icons.bar_chart,
            lineIcon: CozyIcon.bars,
            divider: false,
            onTap: () => context.push('/statistics'),
          ),
        ],
      ),
    );
  }
}
