import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/admin_report.dart';
import '../providers/admin_reports_provider.dart';
import '../utils/admin_format.dart';
import 'admin_detail_row.dart';
import 'admin_report_action.dart';
import 'admin_report_style.dart';

/// Mô tả, phản hồi và các nút thao tác của một báo cáo: phần mở rộng của thẻ, và
/// phần dưới của hộp chi tiết. Người gửi, ngày và trạng thái do nơi dùng hiện.
class AdminReportBody extends StatelessWidget {
  const AdminReportBody({super.key, required this.item, required this.onAction});

  final AdminReport item;
  final ValueChanged<AdminReportAction> onAction;

  @override
  Widget build(BuildContext context) {
    final report = item.report;
    final response = report.adminResponse?.trim() ?? '';
    final label = Theme.of(context).textTheme.titleSmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminDetailRow('Loại', AdminReportsProvider.types[report.type] ?? report.type),
        if (report.resolvedAt case final resolvedAt?) AdminDetailRow('Ngày xử lý xong', adminDate(resolvedAt)),
        AppGap.md,
        Text('Mô tả', style: label),
        AppGap.xs,
        SelectableText(report.description),
        if (response.isNotEmpty) ...[
          AppGap.md,
          Text('Phản hồi từ quản trị', style: label),
          AppGap.xs,
          SelectableText(response),
        ],
        AppGap.lg,
        _Actions(item: item, onAction: onAction),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.item, required this.onAction});

  final AdminReport item;
  final ValueChanged<AdminReportAction> onAction;

  @override
  Widget build(BuildContext context) {
    final report = item.report;
    final open = report.status == 'pending' || report.status == 'in_progress';
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final action in AdminReportAction.forStatus(report.status))
          switch (action) {
            AdminReportAction.respond => FilledButton.icon(
                onPressed: () => onAction(action),
                icon: Icon(action.icon, size: 18),
                label: Text(action.label),
              ),
            AdminReportAction.delete => IconButton(
                tooltip: action.label,
                onPressed: () => onAction(action),
                icon: Icon(action.icon, color: context.colors.error),
              ),
            _ => OutlinedButton.icon(
                onPressed: () => onAction(action),
                icon: Icon(action.icon, size: 18),
                label: Text(action.label),
              ),
          },
        if (open) _PriorityMenu(priority: report.priority, onAction: onAction),
      ],
    );
  }
}

/// Đặt mức ưu tiên: người gửi không chọn, quản trị viên xếp khi xem báo cáo.
class _PriorityMenu extends StatelessWidget {
  const _PriorityMenu({required this.priority, required this.onAction});

  final String priority;
  final ValueChanged<AdminReportAction> onAction;

  @override
  Widget build(BuildContext context) {
    final current = AdminReportAction.priorities.where((action) => action.priority == priority).firstOrNull;
    return PopupMenuButton<AdminReportAction>(
      tooltip: 'Đặt mức ưu tiên',
      initialValue: current,
      onSelected: onAction,
      itemBuilder: (context) => [
        for (final action in AdminReportAction.priorities) PopupMenuItem(value: action, child: Text(action.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Text(
          'Ưu tiên: ${adminReportPriorityStyle(priority).$2} ▾',
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    );
  }
}
