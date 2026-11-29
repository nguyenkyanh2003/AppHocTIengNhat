import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';

/// Lời nhắc ôn tập trên nền hồng phấn: số thẻ từ vựng và Kanji đến hạn ôn theo
/// lịch SRS, kèm nút vào phiên ôn. Màn chủ chỉ dựng khối này khi có thẻ đến hạn.
class HomeReviewCard extends StatelessWidget {
  const HomeReviewCard({super.key, required this.dueCount});

  final int dueCount;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: calm.reminder, borderRadius: AppRadius.lgAll),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: calm.card, borderRadius: AppRadius.buttonAll),
            child: Icon(Icons.style_outlined, size: 22, color: calm.streakIcon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.homeReviewDue(dueCount),
                    style: AppTypography.ui(size: 16, weight: FontWeight.w800, color: calm.textPrimary)),
                const SizedBox(height: 2),
                Text(l10n.homeReviewHint,
                    style: AppTypography.ui(size: 13, color: calm.onReminderMuted, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => context.push('/srs'),
            style: FilledButton.styleFrom(
              backgroundColor: calm.card,
              foregroundColor: calm.textPrimary,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: AppTypography.ui(size: 15, weight: FontWeight.w700),
            ),
            child: Text(l10n.homeReviewCta),
          ),
        ],
      ),
    );
  }
}
