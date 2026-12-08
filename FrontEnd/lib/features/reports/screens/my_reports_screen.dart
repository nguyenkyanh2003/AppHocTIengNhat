import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/report_provider.dart';
import '../models/report.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/paged_list_view.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({Key? key}) : super(key: key);

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportProvider>(context, listen: false).loadMyReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, _) {
        return AsyncView<List<Report>>(
          state: provider.myReports,
          onRetry: () => provider.loadMyReports(),
          isEmpty: (reports) => reports.isEmpty,
          emptyTitle: 'Bạn chưa gửi báo cáo nào',
          builder: (context, reports) => PagedListView<Report>(
            items: reports,
            padding: AppSpacing.page,
            hasMore: provider.hasMore,
            isLoadingMore: provider.isLoadingMore,
            loadMoreError: provider.loadMoreError,
            onLoadMore: provider.loadMore,
            itemBuilder: (context, report) => _buildReportCard(context, report, provider),
          ),
        );
      },
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    Report report,
    ReportProvider provider,
  ) {
    final colors = context.colors;
    final status = _getStatusColor(report.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        padding: EdgeInsets.zero,
        radius: 18,
        child: Theme(
          // Đường kẻ mặc định của ExpansionTile khi mở thừa trong thẻ có viền.
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.md, AppSpacing.xs),
            childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            iconColor: colors.primary,
            collapsedIconColor: colors.textSecondary,
            title: Text(
              report.title,
              style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                    decoration: BoxDecoration(
                      color: status.withValues(alpha: colors.isDark ? 0.22 : 0.14),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      _getStatusLabel(report.status),
                      style: AppTypography.ui(
                        size: AppTypography.caption,
                        weight: FontWeight.w800,
                        color: colors.readable(status),
                      ),
                    ),
                  ),
                  Text(
                    _getTypeLabel(report.type),
                    style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            children: [
              Text(
                report.description,
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.55),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Mức độ ${_getPriorityLabel(report.priority).toLowerCase()} · '
                'Gửi ngày ${report.createdAt.day}/${report.createdAt.month}/${report.createdAt.year}',
                style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary),
              ),
              if (report.adminResponse != null) ...[
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: CozyPanel(
                    color: colors.tint,
                    borderColor: colors.primary.withValues(alpha: 0.3),
                    radius: 14,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('Phản hồi từ quản trị viên'),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          report.adminResponse ?? '',
                          style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'bug':
        return 'Lỗi ứng dụng';
      case 'suggestion':
        return 'Gợi ý cải thiện';
      case 'content':
        return 'Vấn đề nội dung';
      default:
        return 'Khác';
    }
  }

  String _getPriorityLabel(String priority) {
    switch (priority) {
      case 'low':
        return 'Thấp';
      case 'medium':
        return 'Trung bình';
      case 'high':
        return 'Cao';
      default:
        return priority;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Chờ xử lý';
      case 'approved':
        return 'Đã giải quyết';
      case 'rejected':
        return 'Bị từ chối';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.neutral;
    }
  }
}
