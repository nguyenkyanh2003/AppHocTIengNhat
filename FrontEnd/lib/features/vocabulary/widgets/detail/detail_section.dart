import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_marks.dart';

/// Khung chung cho mọi khối của màn chi tiết từ vựng: tờ giấy viền mảnh, bo
/// góc lớn, không bóng — cùng chất liệu với thẻ ở các màn theo bản thiết kế.
class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final Widget child;
  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: CozyPanel(
        radius: 22,
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    IconSquare(icon!, size: 32),
                    AppGap.md,
                  ],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title!,
                        style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              AppGap.lg,
            ],
            child,
          ],
        ),
      ),
    );
  }
}
