import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_dialog.dart';
import '../models/admin_report.dart';
import '../providers/admin_reports_provider.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';

/// Hộp thoại phản hồi một báo cáo; đã phản hồi trước đó thì mở ra để sửa lại.
/// [context] phải nằm dưới [AdminReportsProvider] của màn quản lý báo cáo.
Future<void> showAdminReportResponseForm(BuildContext context, AdminReport item) async {
  final reports = context.read<AdminReportsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final sent = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => _ResponseDialog(item: item, reports: reports),
  );
  if (sent ?? false) showAdminMessage(messenger, 'Đã gửi phản hồi.');
}

class _ResponseDialog extends StatefulWidget {
  const _ResponseDialog({required this.item, required this.reports});

  final AdminReport item;
  final AdminReportsProvider reports;

  @override
  State<_ResponseDialog> createState() => _ResponseDialogState();
}

class _ResponseDialogState extends State<_ResponseDialog> {
  late final _response = TextEditingController(text: widget.item.report.adminResponse);

  @override
  void dispose() {
    _response.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminFormDialog(
      title: 'Phản hồi báo cáo',
      submitLabel: 'Gửi',
      onSubmit: () => widget.reports.respond(widget.item, _response.text.trim()),
      children: [
        TextFormField(
          autofocus: true,
          controller: _response,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Phản hồi', alignLabelWithHint: true),
          validator: adminRequired,
        ),
      ],
    );
  }
}
