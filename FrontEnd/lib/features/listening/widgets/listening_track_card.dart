import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/listening.dart';

/// Một bài nghe trong danh sách: tình huống bằng tiếng Việt, tên gốc tiếng
/// Nhật, số đoạn nghe và điểm cao nhất.
class ListeningTrackCard extends StatelessWidget {
  const ListeningTrackCard({super.key, required this.track, required this.onTap});

  final ListeningTrack track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final best = track.bestScore;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CozyPanel(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 14, 12, 14),
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.titleVi,
                      style: AppTypography.ui(
                          size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(track.titleJa, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('${track.clipCount} đoạn nghe',
                          style: AppTypography.ui(
                              size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                      if (best != null) SoftPill(track.passed ? 'Đạt · $best điểm' : 'Cao nhất $best điểm'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (track.passed)
              Semantics(
                label: 'Đã đạt',
                child: LineIcon(CozyIcon.check, size: 20, strokeWidth: 2.5, color: colors.readable(colors.ok)),
              )
            else
              LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}
