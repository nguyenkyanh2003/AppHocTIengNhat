import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Thứ hạng của chính người dùng.
class LeaderboardUserRankCard extends StatelessWidget {
  const LeaderboardUserRankCard({super.key, required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: CozyPanel(
        radius: 18,
        color: colors.tint,
        borderColor: colors.primary.withValues(alpha: 0.35),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Hạng của bạn',
                style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
              ),
            ),
            Text('#$rank', style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.primaryStrong)),
          ],
        ),
      ),
    );
  }
}
