import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../models/dashboard.dart';
import '../models/timeline_chart.dart';
import '../providers/progress_provider.dart';
import '../widgets/progress_activity_chart.dart';
import '../widgets/progress_level_breakdown.dart';
import '../widgets/progress_period_selector.dart';
import '../widgets/progress_stat_tile.dart';
import '../../../shared/widgets/responsive_grid.dart';
import '../../../app/theme/calm_colors.dart';
import '../widgets/progress_panel.dart';

class UserStatisticsScreen extends StatefulWidget {
  const UserStatisticsScreen({super.key});

  @override
  State<UserStatisticsScreen> createState() => _UserStatisticsScreenState();
}

class _UserStatisticsScreenState extends State<UserStatisticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() => context.read<ProgressProvider>().loadDashboardData();

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>();

    return AppScaffold(
      title: 'Thống kê chi tiết',
      body: AsyncView<ProgressDashboard>(
        state: progress.dashboard,
        onRetry: _loadData,
        builder: (context, dashboard) {
          final period = TimelineSummary.of(dashboard.timeline);

          return RefreshIndicator(
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ContentPane(
                maxWidth: AppContentWidth.dashboard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Heading('Trong kỳ'),
                    ProgressPeriodSelector(provider: progress),
                    AppGap.md,
                    ResponsiveGrid(
                      children: [
                        ProgressStatTile(
                          icon: Icons.star_outline,
                          label: 'XP nhận được, kể cả huy hiệu',
                          value: '${period.xp}',
                          color: AppColors.warning,
                        ),
                        ProgressStatTile(
                          icon: Icons.menu_book_outlined,
                          label: 'Bài học hoàn thành',
                          value: '${period.lessons}',
                          color: AppColors.lesson,
                        ),
                        ProgressStatTile(
                          icon: Icons.quiz_outlined,
                          label: 'Bài tập đã nộp',
                          value: '${period.exercises}',
                          color: AppColors.exercise,
                        ),
                        ProgressStatTile(
                          icon: Icons.timer_outlined,
                          label: 'Thời gian làm bài',
                          value: formatStudySeconds(period.seconds),
                          color: AppColors.progress,
                        ),
                      ],
                    ),
                    AppGap.lg,
                    ProgressPanel(
                      child: ProgressActivityChart(
                        timeline: dashboard.timeline,
                        period: progress.selectedPeriod,
                      ),
                    ),
                    // Tổng số từ, Kanji, bài học và chuỗi ngày nằm ở trang Tiến độ; màn này
                    // chỉ thêm phần Tiến độ không có: số liệu theo kỳ và theo trình độ.
                    // Cùng một con số ở năm màn thì người học không biết tin màn nào.
                    const _Heading('Phân tích chi tiết'),
                    ProgressLevelBreakdown(breakdown: dashboard.breakdown),
                    AppGap.xl,
                    CozyOutlineButton(
                      label: 'Xuất dữ liệu học tập',
                      onPressed: () => context.push('/export'),
                    ),
                    AppGap.xl,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Text(
        text,
        style: AppTypography.ui(
          size: AppTypography.subtitle,
          weight: FontWeight.w800,
          color: CalmColors.of(context).textPrimary,
        ),
      ),
    );
  }
}
