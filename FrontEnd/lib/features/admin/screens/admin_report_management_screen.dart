import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/admin_report.dart';
import '../providers/admin_reports_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_filters.dart';
import '../widgets/admin_report_actions.dart';
import '../widgets/admin_report_card.dart';
import '../widgets/admin_report_style.dart';
import '../widgets/admin_report_table.dart';
import '../widgets/admin_stat_bar.dart';

/// Báo cáo người học gửi lên. [service] chỉ để test truyền service giả.
class AdminReportManagementScreen extends StatelessWidget {
  const AdminReportManagementScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminReportsProvider(service: service)..load(),
      child: const _ReportsView(),
    );
  }
}

class _ReportsView extends StatelessWidget {
  const _ReportsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminReportsProvider>();

    return AppScaffold(
      title: 'Quản lý báo cáo',
      actions: [
        IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: provider.load),
        AdminTypeFilterButton(
          options: AdminReportsProvider.types,
          selected: provider.type,
          onSelected: provider.selectType,
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            AsyncView<AdminReportStats>(
              state: provider.stats,
              compact: true,
              builder: (context, stats) => AdminStatBar(stats: [
                (label: 'Tổng', value: '${stats.total}', color: null),
                (label: 'Chờ xử lý', value: '${stats.pending}', color: AdminReportStatus.colorOf('pending')),
                (label: 'Đang xử lý', value: '${stats.inProgress}', color: AdminReportStatus.colorOf('in_progress')),
                (label: 'Đã xong', value: '${stats.resolved}', color: AdminReportStatus.colorOf('resolved')),
              ]),
            ),
            AppGap.sm,
            AdminFilterChips<String?>(
              options: [
                (null, 'Tất cả'),
                for (final MapEntry(:key, :value) in AdminReportStatus.labels.entries) (key, value),
              ],
              selected: provider.status,
              onSelected: provider.selectStatus,
              colorOf: (status) => status == null ? null : AdminReportStatus.colorOf(status),
            ),
            if (provider.isRefreshing) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: AsyncView<List<AdminReport>>(
                state: provider.reports,
                onRetry: provider.load,
                isEmpty: (reports) => reports.isEmpty,
                emptyTitle: 'Không có báo cáo nào',
                emptyIcon: Icons.flag_outlined,
                builder: (context, reports) => AdaptiveTable<AdminReport>(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  items: reports,
                  onRefresh: provider.load,
                  rowKey: (item) => ValueKey(item.report.id),
                  columns: adminReportColumns(),
                  cardBuilder: (context, item) => AdminReportCard(item: item),
                  onRowTap: (item) => showAdminReportDetails(context, item),
                  paging: TablePaging(
                    hasMore: provider.hasMore,
                    isLoadingMore: provider.isLoadingMore,
                    error: provider.loadMoreError,
                    onLoadMore: provider.loadMore,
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
