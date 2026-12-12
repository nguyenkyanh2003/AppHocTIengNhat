import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/admin_report.dart';
import 'admin_report_dialogs.dart';
import 'admin_report_style.dart';
import 'admin_user_style.dart';

/// Một báo cáo ở khổ hẹp.
class AdminReportCard extends StatelessWidget {
  const AdminReportCard({super.key, required this.item});

  final AdminReport item;

  @override
  Widget build(BuildContext context) {
    final report = item.report;
    final (typeColor, typeIcon) = adminReportTypeStyle(report.type);
    final (priorityColor, priorityLabel) = adminReportPriorityStyle(context, report.priority);
    final response = report.adminResponse?.trim() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: typeColor,
          child: Icon(typeIcon, color: AppColors.onFill(typeColor), size: 20),
        ),
        title: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            AdminBadge(label: priorityLabel, color: priorityColor),
          ],
        ),
        subtitle: Text('${item.reporter} · ${adminDate(report.createdAt)}'),
        trailing: AdminBadge(
          label: AdminReportStatus.labels[report.status] ?? report.status,
          color: AdminReportStatus.colorOf(report.status),
          filled: true,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mô tả:', style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                Text(report.description, style: AppTypography.ui(size: AppTypography.bodySmall)),
                const SizedBox(height: AppSpacing.lg),
                if (response.isNotEmpty) ...[
                  _Response(response),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _Actions(item: item),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Response extends StatelessWidget {
  const _Response(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.success),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phản hồi từ quản trị:',
            style: TextStyle(fontWeight: FontWeight.bold, color: context.colors.readable(AppColors.success)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(text),
        ],
      ),
    );
  }
}

/// Phản hồi, chuyển bước xử lý tiếp theo, xoá.
class _Actions extends StatelessWidget {
  const _Actions({required this.item});

  final AdminReport item;

  @override
  Widget build(BuildContext context) {
    final status = item.report.status;
    final next = switch (status) {
      'pending' => ('in_progress', 'Bắt đầu xử lý', Icons.play_arrow),
      'in_progress' => ('resolved', 'Đánh dấu xong', Icons.check),
      _ => null,
    };

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (status != 'resolved')
          ElevatedButton.icon(
            onPressed: () => showAdminReportResponseDialog(context, item),
            icon: const Icon(Icons.reply, size: 18),
            label: const Text('Phản hồi'),
          ),
        // Đã xong thì không đổi mức nữa: gửi lại trạng thái "xong" sẽ ghi lại thời điểm xử lý.
        if (status != 'resolved' && status != 'rejected') _PriorityMenu(item: item),
        if (next case (final nextStatus, final label, final icon))
          OutlinedButton.icon(
            onPressed: () => runAdminReportAction(
              context,
              (reports) => reports.setStatus(item, nextStatus),
              done: 'Đã cập nhật trạng thái.',
            ),
            icon: Icon(icon, size: 18),
            label: Text(label),
          ),
        IconButton(
          tooltip: 'Xoá báo cáo',
          onPressed: () => confirmDeleteAdminReport(context, item),
          icon: Icon(Icons.delete_outline, color: context.colors.error),
        ),
      ],
    );
  }
}

/// Đặt mức ưu tiên: người gửi không chọn, quản trị viên xếp khi xem báo cáo.
class _PriorityMenu extends StatelessWidget {
  const _PriorityMenu({required this.item});

  final AdminReport item;

  @override
  Widget build(BuildContext context) {
    final (_, current) = adminReportPriorityStyle(context, item.report.priority);
    return PopupMenuButton<String>(
      tooltip: 'Đặt mức ưu tiên',
      initialValue: item.report.priority,
      onSelected: (priority) => runAdminReportAction(
        context,
        (reports) => reports.setPriority(item, priority),
        done: 'Đã đặt mức ưu tiên.',
      ),
      itemBuilder: (context) => [
        for (final priority in adminReportPriorities)
          PopupMenuItem(value: priority, child: Text(adminReportPriorityStyle(context, priority).$2)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
        child: Text('Ưu tiên: $current ▾', style: Theme.of(context).textTheme.labelLarge),
      ),
    );
  }
}
