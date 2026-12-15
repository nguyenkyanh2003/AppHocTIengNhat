import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';

/// Các màn đi cùng chuỗi ngày, mỗi mục có tên và một dòng mô tả.
///
/// Trước đây là bốn icon không chữ trên thanh trên cùng (lịch, chỉnh, cúp, biểu
/// đồ) — người học phải đoán nghĩa từng cái. Chỉ "Mục tiêu và nhắc học" còn ở
/// thanh trên, vì đó là cài đặt của chính màn này.
class StreakLinksPanel extends StatelessWidget {
  const StreakLinksPanel({super.key});

  static const links = [
    (
      path: '/streak/calendar',
      label: 'Lịch học',
      subtitle: 'Những ngày đã học trong tháng',
      icon: Icons.calendar_month_outlined,
    ),
    (
      path: '/achievements',
      label: 'Thành tích',
      subtitle: 'Huy hiệu đã đạt và sắp đạt',
      icon: Icons.emoji_events_outlined,
    ),
    (
      path: '/leaderboard',
      label: 'Bảng xếp hạng',
      subtitle: 'XP của bạn so với mọi người',
      icon: Icons.leaderboard_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: AppRadius.lg,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          for (final (index, link) in links.indexed) ...[
            if (index > 0) Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg, color: colors.border),
            _LinkRow(
              label: link.label,
              subtitle: link.subtitle,
              icon: link.icon,
              onTap: () => context.push(link.path),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.subtitle, required this.icon, required this.onTap});

  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$label. $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              children: [
                IconSquare(icon),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: AppTypography.ui(
                              size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary)),
                      Text(subtitle,
                          style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
                    ],
                  ),
                ),
                LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
