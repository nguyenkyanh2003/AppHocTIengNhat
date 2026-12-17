import 'package:flutter/material.dart';

/// Thao tác trên một báo cáo, dùng chung cho thẻ, menu của bảng và hộp chi tiết.
enum AdminReportAction {
  respond('Phản hồi', Icons.reply),
  start('Bắt đầu xử lý', Icons.play_arrow, status: 'in_progress'),
  resolve('Đánh dấu xong', Icons.check, status: 'resolved'),
  reject('Từ chối', Icons.block, status: 'rejected'),
  reopen('Mở lại', Icons.undo, status: 'in_progress'),
  priorityLow('Thấp', Icons.flag_outlined, priority: 'low'),
  priorityMedium('Trung bình', Icons.flag_outlined, priority: 'medium'),
  priorityHigh('Cao', Icons.flag_outlined, priority: 'high'),
  priorityUrgent('Khẩn cấp', Icons.flag_outlined, priority: 'urgent'),
  delete('Xoá báo cáo', Icons.delete_outline);

  const AdminReportAction(this.label, this.icon, {this.status, this.priority});

  final String label;
  final IconData icon;

  /// Trạng thái mà thao tác chuyển tới.
  final String? status;

  /// Mức ưu tiên mà thao tác đặt.
  final String? priority;

  static final priorities = [for (final action in values) if (action.priority != null) action];

  /// Các bước làm được từ trạng thái [status] của báo cáo. Mức ưu tiên chỉ có
  /// nghĩa khi báo cáo còn mở, nên không nằm ở đây mà ở [priorities].
  static List<AdminReportAction> forStatus(String status) => switch (status) {
        'pending' => const [respond, start, resolve, reject, delete],
        'in_progress' => const [respond, resolve, reject, delete],
        _ => const [respond, reopen, delete],
      };
}
