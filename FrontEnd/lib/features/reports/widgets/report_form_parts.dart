import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Nhãn nhỏ viết hoa trên mỗi ô của form báo cáo.
class ReportFieldLabel extends StatelessWidget {
  const ReportFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SectionLabel(text),
    );
  }
}

/// Lỗi gửi báo cáo, hiện ngay dưới nút gửi.
class ReportErrorBox extends StatelessWidget {
  const ReportErrorBox(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        border: Border.all(color: context.colors.error.withValues(alpha: 0.5)),
        borderRadius: AppRadius.mdAll,
      ),
      child: Text(
        message,
        style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w600, color: context.colors.error),
      ),
    );
  }
}
