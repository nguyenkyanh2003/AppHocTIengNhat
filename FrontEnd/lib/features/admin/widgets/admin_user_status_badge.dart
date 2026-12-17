import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import 'admin_badge.dart';

/// Nhãn tiếng Việt của trạng thái tài khoản.
String adminUserStatusLabel(String status) => switch (status) {
      'active' => 'Hoạt động',
      'inactive' => 'Ngưng dùng',
      'locked' => 'Tạm khoá',
      'banned' => 'Bị khoá',
      _ => status,
    };

/// Nhãn trạng thái tài khoản.
class AdminUserStatusBadge extends StatelessWidget {
  const AdminUserStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => AdminBadge(
        label: adminUserStatusLabel(status),
        color: switch (status) {
          'active' => AppColors.success,
          'banned' || 'locked' => AppColors.error,
          _ => AppColors.neutral,
        },
      );
}
