import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/dashboard.dart';
import '../models/timeline_chart.dart';

/// Biểu đồ cột XP theo ngày (theo tháng ở kỳ một năm).
///
/// Có trục: vạch lưới ở mức cao nhất và một nửa, số XP ghi ở đầu trục, nên đọc
/// được "cột này bao nhiêu" mà không phải chạm. Chỉ cột cao nhất ghi số trên
/// đầu — ghi số lên mọi cột thì không số nào còn đọc được.
class ProgressActivityChart extends StatelessWidget {
  const ProgressActivityChart({
    super.key,
    required this.timeline,
    required this.period,
    this.now,
  });

  final List<TimelineData> timeline;
  final String period;

  /// Chỉ test truyền vào để cố định ngày.
  final DateTime? now;

  static const _height = 160.0;
  static const _labelHeight = 18.0;
  static const _valueHeight = 16.0;
  static const _axisWidth = 40.0;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final bars = chartBars(timeline, period: period, now: now ?? DateTime.now());
    final maxXp = bars.fold<int>(0, (max, bar) => bar.xp > max ? bar.xp : max);
    final total = bars.fold<int>(0, (sum, bar) => sum + bar.xp);

    if (maxXp == 0) {
      return SizedBox(
        height: _height,
        child: Center(
          child: Text('Chưa có hoạt động trong kỳ này',
              style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textSecondary)),
        ),
      );
    }

    final peakIndex = bars.indexWhere((bar) => bar.xp == maxXp);
    final axisStyle = AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary);

    return Semantics(
      container: true,
      label: 'Biểu đồ XP theo thời gian: tổng $total XP, cao nhất $maxXp XP',
      child: SizedBox(
        height: _height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Trục đứng: số XP ở đúng độ cao của vạch lưới.
            SizedBox(
              width: _axisWidth,
              child: Padding(
                padding: const EdgeInsets.only(top: _valueHeight, bottom: _labelHeight),
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final (fraction, value) in [(1.0, maxXp), (0.5, (maxXp / 2).round()), (0.0, 0)])
                        Positioned(
                          right: AppSpacing.xs,
                          top: constraints.maxHeight * (1 - fraction) - 8,
                          child: Text('$value', style: axisStyle),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  // Vạch lưới mảnh, nằm dưới cột.
                  Positioned.fill(
                    top: _valueHeight,
                    bottom: _labelHeight,
                    child: LayoutBuilder(
                      builder: (context, constraints) => Stack(
                        children: [
                          for (final fraction in [1.0, 0.5])
                            Positioned(
                              left: 0,
                              right: 0,
                              top: constraints.maxHeight * (1 - fraction),
                              child: SizedBox(height: 1, child: ColoredBox(color: calm.divider)),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: SizedBox(height: 1, child: ColoredBox(color: calm.cardBorder)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (index, bar) in bars.indexed)
                        Expanded(
                          child: _Bar(
                            bar: bar,
                            ratio: bar.xp / maxXp,
                            dense: bars.length > 12,
                            showValue: index == peakIndex,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.bar, required this.ratio, required this.dense, required this.showValue});

  final ChartBar bar;
  final double ratio;

  /// Nhiều cột thì nhãn phải được phép tràn ra hai bên cột, nếu không sẽ xuống dòng.
  final bool dense;

  /// Ghi số XP trên đầu cột (chỉ cột cao nhất).
  final bool showValue;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final label = Text(
      bar.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary),
    );
    final value = Text(
      '${bar.xp}',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: calm.textPrimary),
    );

    return Tooltip(
      message: '${bar.xp} XP',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: ProgressActivityChart._valueHeight,
            child: showValue ? OverflowBox(maxWidth: 56, child: value) : null,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: ratio == 0 ? 0.02 : ratio,
                widthFactor: dense ? 0.7 : 0.55,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    // XP cùng một màu ở mọi biểu đồ (AppColors.chartXp).
                    color: ratio == 0 ? calm.cardBorder : context.colors.chartXp,
                    // Bo tròn đầu cột, chân cột vuông đặt trên đường đáy.
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.xs)),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: ProgressActivityChart._labelHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: dense ? OverflowBox(maxWidth: 48, child: label) : FittedBox(fit: BoxFit.scaleDown, child: label),
            ),
          ),
        ],
      ),
    );
  }
}
