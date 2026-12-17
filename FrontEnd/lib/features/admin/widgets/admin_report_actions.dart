import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../models/admin_report.dart';
import '../providers/admin_reports_provider.dart';
import '../utils/admin_format.dart';
import 'admin_detail_row.dart';
import 'admin_feedback.dart';
import 'admin_report_action.dart';
import 'admin_report_body.dart';
import 'admin_report_dialogs.dart';
import 'admin_report_style.dart';

/// Chạy [action] trên [item] rồi báo kết quả. [context] phải nằm dưới
/// [AdminReportsProvider] của màn quản lý báo cáo.
Future<void> runAdminReportAction(BuildContext context, AdminReportAction action, AdminReport item) async {
  final reports = context.read<AdminReportsProvider>();
  switch (action) {
    case AdminReportAction.respond:
      await showAdminReportResponseForm(context, item);
    case AdminReportAction.delete:
      final confirmed = await confirmAdminAction(
        context,
        title: 'Xác nhận xoá',
        message: 'Xoá báo cáo "${item.report.title}"?',
        confirmLabel: 'Xoá',
        danger: true,
      );
      if (!confirmed || !context.mounted) return;
      await runAdminWrite(context, () => reports.delete(item), done: 'Đã xoá báo cáo.');
    case AdminReportAction(:final priority?):
      await runAdminWrite(context, () => reports.setPriority(item, priority), done: 'Đã đặt mức ưu tiên.');
    case AdminReportAction(:final status):
      await runAdminWrite(context, () => reports.setStatus(item, status!), done: 'Đã cập nhật trạng thái.');
  }
}

/// Hộp chi tiết của một báo cáo, mở từ dòng của bảng. Chọn thao tác thì đóng hộp
/// rồi chạy: báo cáo trong hộp đã cũ ngay sau khi ghi.
Future<void> showAdminReportDetails(BuildContext context, AdminReport item) async {
  final action = await showAppDialog<AdminReportAction>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(item.report.title),
      scrollable: true,
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDetailRow('Người gửi', item.reporter),
            AdminDetailRow('Ngày gửi', adminDate(item.report.createdAt)),
            AdminDetailRow('Trạng thái', AdminReportStatus.labels[item.report.status] ?? item.report.status),
            AdminReportBody(item: item, onAction: (action) => Navigator.pop(context, action)),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
    ),
  );
  if (action != null && context.mounted) await runAdminReportAction(context, action, item);
}

/// Menu thao tác của một dòng trong bảng báo cáo.
class AdminReportMenu extends StatelessWidget {
  const AdminReportMenu({super.key, required this.item});

  final AdminReport item;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<AdminReportAction>(
      tooltip: 'Thao tác',
      onSelected: (action) => runAdminReportAction(context, action, item),
      itemBuilder: (context) => [
        for (final action in AdminReportAction.forStatus(item.report.status))
          PopupMenuItem(
            value: action,
            child: Text(
              action.label,
              style: action == AdminReportAction.delete ? TextStyle(color: context.colors.error) : null,
            ),
          ),
      ],
    );
  }
}
