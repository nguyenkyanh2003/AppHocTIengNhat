import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/help_faq.dart';

/// Ô thao tác nhanh ở đầu màn Trợ giúp.
class HelpQuickActionCard extends StatelessWidget {
  const HelpQuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      onTap: onTap,
      radius: 18,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconSquare(icon, color: color, size: 40),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Một câu hỏi thường gặp, bấm để mở câu trả lời.
class HelpFaqTile extends StatelessWidget {
  const HelpFaqTile({
    super.key,
    required this.item,
  });

  final FAQItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Theme(
      // Bỏ hai đường kẻ ExpansionTile tự vẽ khi mở: các câu đã ngăn bằng Divider.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: colors.primary,
        collapsedIconColor: colors.textSecondary,
        title: Text(
          item.question,
          style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary),
        ),
        children: [
          Text(
            item.answer,
            style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }
}
