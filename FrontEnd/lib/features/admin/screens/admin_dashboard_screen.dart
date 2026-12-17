import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/responsive_grid.dart';
import '../models/admin_dashboard_summary.dart';
import '../providers/admin_dashboard_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_dashboard_widgets.dart';

/// Bảng điều khiển quản trị. Provider tạo cùng màn và huỷ khi rời màn;
/// [service] chỉ để test truyền service giả.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminDashboardProvider(service: service)..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminDashboardProvider>();

    return AppScaffold(
      title: 'Bảng điều khiển',
      actions: [
        IconButton(
          tooltip: 'Tải lại',
          icon: const Icon(Icons.refresh),
          onPressed: provider.load,
        ),
      ],
      body: AsyncView<AdminDashboardSummary>(
        state: provider.summary,
        onRetry: provider.load,
        builder: (context, summary) => RefreshIndicator(
          onRefresh: provider.load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ContentPane(
              maxWidth: AppContentWidth.dashboard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Overview(summary: summary),
                  const _Heading('Quản lý nhanh'),
                  _QuickActions(summary: summary),
                  const _Heading('Hoạt động gần đây'),
                  if (summary.activities.isEmpty)
                    Text(
                      'Chưa có hoạt động nào.',
                      style: TextStyle(color: context.colors.textSecondary),
                    )
                  else
                    for (final activity in summary.activities) AdminActivityTile(activity: activity),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.summary});

  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ResponsiveGrid(
        children: [
          AdminStatTile(
            icon: Icons.people_outline,
            value: '${summary.totalUsers}',
            label: 'Người dùng',
          ),
          AdminStatTile(
            icon: Icons.school_outlined,
            value: '${summary.totalLessons}',
            label: 'Bài học',
          ),
          AdminStatTile(
            icon: Icons.flag_outlined,
            value: '${summary.pendingReports}',
            label: 'Báo cáo chờ xử lý',
          ),
          AdminStatTile(
            icon: Icons.bolt,
            value: '${summary.activeToday}',
            label: 'Hoạt động hôm nay',
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.summary});

  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    AdminActionCard tile(String title, String subtitle, Color color,
            IconData icon, String path) =>
        AdminActionCard(
          title: title,
          subtitle: subtitle,
          color: color,
          icon: icon,
          onTap: () => context.push(path),
        );

    return ResponsiveGrid(
      minTileWidth: 170,
      children: [
        tile('Người dùng', 'Tài khoản và phân quyền', AppColors.primary, Icons.people_outline, '/admin/users'),
        tile('Nội dung', 'Bài học, từ vựng, kanji', AppColors.success, Icons.library_books, '/admin/content'),
        tile('Bài tập', 'Câu hỏi và đáp án', AppColors.exercise, Icons.quiz_outlined, '/admin/exercises'),
        tile(
          'Báo cáo',
          _waiting(summary.pendingReports, 'báo cáo chờ xử lý', orElse: 'Phản hồi từ người học'),
          AppColors.warning,
          Icons.flag_outlined,
          '/admin/reports',
        ),
        tile('Thành tích', 'Huy hiệu và điều kiện', AppColors.kanji, Icons.emoji_events_outlined, '/admin/achievements'),
        tile(
          'Giao dịch',
          _waiting(summary.pendingTransactions, 'giao dịch chờ duyệt', orElse: 'Lịch sử thanh toán'),
          AppColors.info,
          Icons.receipt_long,
          '/admin/transactions',
        ),
        tile('Thống kê', 'Hoạt động hệ thống', AppColors.error, Icons.analytics, '/admin/analytics'),
      ],
    );
  }
}

/// Việc đang chờ thì nói số lượng ngay trên ô, hết việc thì giới thiệu màn.
String _waiting(int count, String what, {required String orElse}) => count == 0 ? orElse : '$count $what';

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Text(
        text,
        style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.bold),
      ),
    );
  }
}
