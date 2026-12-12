import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../reports/providers/report_provider.dart';

/// Hộp thoại báo lỗi.
Future<void> showHelpBugReportDialog(BuildContext context) => showDialog(
      context: context,
      builder: (_) => const _HelpReportDialog(
        title: 'Báo lỗi',
        icon: Icons.bug_report_outlined,
        color: AppColors.warning,
        type: 'bug',
        reportTitle: 'Báo lỗi từ màn Trợ giúp',
        hint: 'Mô tả chi tiết lỗi bạn gặp phải...',
        thanks: 'Cảm ơn bạn đã báo lỗi! Chúng tôi sẽ xem xét và khắc phục.',
      ),
    );

/// Hộp thoại góp ý.
Future<void> showHelpFeedbackDialog(BuildContext context) => showDialog(
      context: context,
      builder: (_) => const _HelpReportDialog(
        title: 'Góp ý & Đề xuất',
        icon: Icons.lightbulb_outline,
        color: AppColors.success,
        type: 'suggestion',
        reportTitle: 'Góp ý từ màn Trợ giúp',
        hint: 'Chia sẻ ý kiến hoặc đề xuất của bạn...',
        thanks: 'Cảm ơn góp ý của bạn! Chúng tôi rất trân trọng.',
      ),
    );

/// Câu hỏi gửi cho quản trị viên. App chưa có email hỗ trợ: câu trả lời nằm
/// ngay trong báo cáo, người hỏi xem ở thẻ "Báo cáo của tôi".
Future<void> showHelpQuestionDialog(BuildContext context) => showDialog(
      context: context,
      builder: (_) => const _HelpReportDialog(
        title: 'Gửi câu hỏi',
        icon: Icons.chat_bubble_outline,
        color: AppColors.primary,
        type: 'other',
        reportTitle: 'Câu hỏi từ màn Trợ giúp',
        hint: 'Bạn cần giúp gì?',
        thanks: 'Đã gửi câu hỏi. Câu trả lời sẽ hiện ở thẻ Báo cáo của tôi trong mục Báo lỗi.',
      ),
    );

/// Gửi nội dung thành một báo cáo thật, để admin đọc được ở màn quản trị và người
/// dùng thấy lại trong "Báo cáo của tôi".
class _HelpReportDialog extends StatefulWidget {
  const _HelpReportDialog({
    required this.title,
    required this.icon,
    required this.color,
    required this.type,
    required this.reportTitle,
    required this.hint,
    required this.thanks,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String type;
  final String reportTitle;
  final String hint;
  final String thanks;

  @override
  State<_HelpReportDialog> createState() => _HelpReportDialogState();
}

class _HelpReportDialogState extends State<_HelpReportDialog> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập nội dung.');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });
    final provider = context.read<ReportProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final error = await provider.createReport(
      type: widget.type,
      title: widget.reportTitle,
      description: text,
    );
    if (!mounted) return;

    if (error == null) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(widget.thanks),
          backgroundColor: AppColors.successStrong,
        ),
      );
      return;
    }
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(widget.icon, color: context.colors.readable(widget.color)),
          const SizedBox(width: 8),
          Expanded(child: Text(widget.title)),
        ],
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 5,
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: _error,
          errorMaxLines: 3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        ElevatedButton(
          onPressed: _sending ? null : _send,
          child: const Text('Gửi'),
        ),
      ],
    );
  }
}
