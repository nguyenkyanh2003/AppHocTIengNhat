import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';

/// Đầu bảng chữ: đã thuộc bao nhiêu chữ của loại đang xem, thanh tiến độ sage
/// mảnh, và lối tắt luyện hàng đầu tiên còn chữ chưa thuộc.
class KanaChartProgress extends StatelessWidget {
  const KanaChartProgress({super.key, required this.progress, required this.script, required this.onPractice});

  final KanaProgress progress;
  final KanaScript script;

  /// Luyện một hàng; `null` là luyện lại từ đầu khi đã thuộc cả bảng.
  final ValueChanged<KanaRow?> onPractice;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = allKana.length;
    final learned = progress.learnedIn(allKana, script);
    final next = progress.nextRow(script);

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Đã thuộc '),
                  TextSpan(text: '$learned'),
                  TextSpan(
                    text: '/$total chữ',
                    style: AppTypography.ui(size: 15, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ]),
                style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary),
              ),
              const SizedBox(height: 6),
              SoftProgressBar(
                value: total == 0 ? 0 : learned / total,
                height: 6,
                fill: AppColors.progress,
                semanticLabel: 'Đã thuộc $learned trên $total chữ',
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Material(
            color: colors.tint,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => onPractice(next),
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Center(
                    heightFactor: 1,
                    child: Text(
                      next == null ? 'Luyện lại từ đầu' : 'Luyện hàng ${next.labelOf(script)}',
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
