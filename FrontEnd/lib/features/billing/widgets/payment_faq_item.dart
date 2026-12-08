import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Một câu hỏi về thanh toán.
class PaymentFaqItem extends StatelessWidget {
  const PaymentFaqItem({
    super.key,
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: colors.primary,
        collapsedIconColor: colors.textSecondary,
        title: Text(
          question,
          style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary),
        ),
        children: [
          Text(
            answer,
            style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }
}
