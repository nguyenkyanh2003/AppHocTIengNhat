import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';

/// Một số liệu kèm biểu tượng, dùng trong các lưới thống kê.
class ProgressStatTile extends StatelessWidget {
  const ProgressStatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: calm.card,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: calm.cardBorder),
      ),
      child: Row(
        children: [
          // Màu nhận diện chỉ ở biểu tượng; số và nhãn giữ màu chữ.
          Icon(icon, color: context.colors.readable(color, on: calm.card), size: 26),
          AppGap.md,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: calm.textPrimary),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thanh tỉ lệ có nhãn hai đầu.
class ProgressShareBar extends StatelessWidget {
  const ProgressShareBar({
    super.key,
    required this.label,
    required this.trailing,
    required this.ratio,
    required this.color,
  });

  final String label;
  final String trailing;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textPrimary),
              ),
            ),
            AppGap.sm,
            Text(
              trailing,
              style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: calm.textPrimary),
            ),
          ],
        ),
        AppGap.xs,
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: calm.cardBorder,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
