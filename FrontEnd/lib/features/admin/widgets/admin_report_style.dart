import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import 'admin_badge.dart';

/// Màu và nhãn của từng trạng thái báo cáo, dùng chung cho số đếm, bộ lọc,
/// thẻ và bảng.
abstract final class AdminReportStatus {
  static const labels = {
    'pending': 'Chờ xử lý',
    'in_progress': 'Đang xử lý',
    'resolved': 'Đã xong',
    'rejected': 'Từ chối',
  };

  static Color colorOf(String status) => switch (status) {
        'pending' => AppColors.warning,
        'in_progress' => AppColors.info,
        'resolved' => AppColors.success,
        _ => AppColors.neutral,
      };
}

/// Màu và biểu tượng của loại báo cáo.
(Color, IconData) adminReportTypeStyle(String type) => switch (type) {
      'bug' => (AppColors.error, Icons.bug_report),
      'suggestion' => (AppColors.primary, Icons.lightbulb_outline),
      'content' => (AppColors.warning, Icons.content_copy),
      _ => (AppColors.neutral, Icons.help),
    };

/// Màu và nhãn mức ưu tiên của báo cáo.
(Color, String) adminReportPriorityStyle(String priority) => switch (priority) {
      'urgent' => (AppColors.error, 'Khẩn cấp'),
      'high' => (AppColors.error, 'Cao'),
      'medium' => (AppColors.warning, 'Trung bình'),
      _ => (AppColors.neutral, 'Thấp'),
    };

/// Nhãn trạng thái của một báo cáo.
class AdminReportStatusBadge extends StatelessWidget {
  const AdminReportStatusBadge({super.key, required this.status, this.filled = false});

  final String status;
  final bool filled;

  @override
  Widget build(BuildContext context) => AdminBadge(
        label: AdminReportStatus.labels[status] ?? status,
        color: AdminReportStatus.colorOf(status),
        filled: filled,
      );
}
