import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Khung một khối số liệu trên các màn Tiến độ: giấy kem có viền mảnh, không
/// bóng đổ — cùng chất liệu với thẻ ở Trang chủ.
class ProgressPanel extends StatelessWidget {
  const ProgressPanel({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpacing.lg)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Tiêu đề một khối, kèm phần phụ bên phải (chọn kỳ...) xuống dòng khi chật.
class ProgressSectionTitle extends StatelessWidget {
  const ProgressSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final heading = Semantics(
      header: true,
      child: Text(title, style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: trailing == null
          ? heading
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [heading, trailing!],
            ),
    );
  }
}

/// Khối chưa có số liệu: một dòng nói vì sao, một dòng nói làm gì để có.
class ProgressEmptyPanel extends StatelessWidget {
  const ProgressEmptyPanel({super.key, required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ProgressPanel(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Icon(icon, size: 48, color: colors.textSecondary),
          AppGap.md,
          Text(title,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.textPrimary)),
          AppGap.xs,
          Text(message,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        ],
      ),
    );
  }
}
