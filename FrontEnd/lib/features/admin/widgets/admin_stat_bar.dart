import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Một con số của [AdminStatBar]; không có [color] thì dùng màu chữ chính.
typedef AdminStat = ({String label, String value, Color? color});

/// Dải vài con số toàn hệ thống ở đầu một màn quản trị.
class AdminStatBar extends StatelessWidget {
  const AdminStatBar({super.key, required this.stats});

  final List<AdminStat> stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
      color: colors.surfaceVariant,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (:label, :value, :color) in stats)
            Expanded(
              child: Column(
                children: [
                  // Số tiền dài thì thu chữ lại, không xuống dòng giữa con số.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: AppTypography.ui(
                        size: AppTypography.title,
                        weight: FontWeight.bold,
                        color: color == null ? colors.textPrimary : colors.readable(color),
                      ),
                    ),
                  ),
                  AppGap.xs,
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
