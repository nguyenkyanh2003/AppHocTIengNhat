import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../jlpt/models/jlpt_models.dart';
import '../models/progress_outlook.dart';
import 'progress_day_labels.dart';

/// Đề thử JLPT gần nhất: đỗ hay chưa, tổng trên thang và điểm cần đạt, rồi
/// thanh từng phần có vạch điểm sàn. Chưa thi lần nào thì mời làm một đề.
class LatestJlptCard extends StatelessWidget {
  const LatestJlptCard({super.key, required this.result});

  final LatestJlpt? result;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = AppTypography.ui(size: 14, weight: FontWeight.w800, color: colors.textSecondary);
    final result = this.result;

    if (result == null) {
      return CozyPanel(
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text('Đề thử JLPT', style: title)),
            const SizedBox(height: AppSpacing.xs),
            Text('Làm một đề thử để biết mình đang cách điểm đỗ bao xa.',
                style: AppTypography.ui(size: 14, color: colors.textPrimary, height: 1.45)),
            CozyTextLink(label: 'Chọn đề thử', onPressed: () => context.push('/jlpt')),
          ],
        ),
      );
    }

    final tone = colors.readable(result.passed ? colors.ok : colors.clay);
    final when = result.takenAt == null ? '' : ' · ${dayMonth(result.takenAt!)}';

    return CozyPanel(
      radius: 20,
      onTap: () => context.push('/jlpt'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(header: true, child: Text('Đề thử ${result.level} gần nhất$when', style: title)),
              ),
              const SizedBox(width: AppSpacing.sm),
              LineIcon(result.passed ? CozyIcon.check : CozyIcon.close, size: 14, strokeWidth: 2.6, color: tone),
              const SizedBox(width: 4),
              Text(result.passed ? 'Đỗ' : 'Chưa đỗ',
                  style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: tone)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${result.totalScore}'),
              TextSpan(
                text: ' / ${result.maxScore} · cần ${result.passMark}',
                style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: colors.textSecondary),
              ),
            ]),
            style: AppTypography.ui(size: 26, weight: FontWeight.w900, color: colors.textPrimary),
          ),
          for (final part in result.parts)
            if (part.available) ...[
              const SizedBox(height: 10),
              _PartRow(part: part),
            ],
        ],
      ),
    );
  }
}

class _PartRow extends StatelessWidget {
  const _PartRow({required this.part});

  final JlptScorePart part;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = part.score ?? 0;
    final ratio = part.max == 0 ? 0.0 : (score / part.max).clamp(0.0, 1.0);
    final floor = part.max == 0 ? 0.0 : part.min / part.max;
    final below = !part.reachedMin;

    return Semantics(
      label: '${part.label} $score trên ${part.max}, điểm sàn ${part.min}${below ? ', chưa qua sàn' : ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(part.label, style: AppTypography.ui(size: 12, weight: FontWeight.w700, color: colors.textPrimary)),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$score',
                    style: AppTypography.ui(size: 12, weight: FontWeight.w900, color: colors.textPrimary)),
                TextSpan(
                    text: '/${part.max} · sàn ${part.min}',
                    style: AppTypography.ui(size: 12, weight: FontWeight.w700, color: colors.textSecondary)),
              ])),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 10,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surfaceVariant,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.border),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: width * ratio,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: below ? colors.clay : colors.chartXp,
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                    ),
                    Positioned(
                      left: (width * floor - 1).clamp(0.0, width - 2),
                      top: -4,
                      bottom: -4,
                      width: 2,
                      child: ColoredBox(color: colors.textPrimary),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
