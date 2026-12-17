import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Nhãn trạng thái bo tròn của trang quản trị, nền nhạt theo [color].
class AdminBadge extends StatelessWidget {
  const AdminBadge({super.key, required this.label, required this.color, this.filled = false});

  final String label;
  final Color color;

  /// Nền đặc màu thay vì nền nhạt.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.18),
        borderRadius: AppRadius.mdAll,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: filled ? AppColors.onFill(color) : context.colors.readable(color),
            ),
      ),
    );
  }
}
