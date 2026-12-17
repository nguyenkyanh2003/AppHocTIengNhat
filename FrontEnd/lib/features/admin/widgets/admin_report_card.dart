import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/admin_report.dart';
import '../utils/admin_format.dart';
import 'admin_badge.dart';
import 'admin_report_actions.dart';
import 'admin_report_body.dart';
import 'admin_report_style.dart';

/// Một báo cáo ở khổ hẹp.
class AdminReportCard extends StatelessWidget {
  const AdminReportCard({super.key, required this.item});

  final AdminReport item;

  @override
  Widget build(BuildContext context) {
    final report = item.report;
    final (typeColor, typeIcon) = adminReportTypeStyle(report.type);
    final (priorityColor, priorityLabel) = adminReportPriorityStyle(report.priority);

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
        trailing: AdminReportStatusBadge(status: report.status, filled: true),
        childrenPadding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AdminReportBody(item: item, onAction: (action) => runAdminReportAction(context, action, item)),
        ],
      ),
    );
  }
}
