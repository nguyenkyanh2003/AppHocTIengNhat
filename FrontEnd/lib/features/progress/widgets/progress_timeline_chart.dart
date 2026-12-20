import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../app/theme/chart_colors.dart';
import '../models/dashboard.dart';
import '../models/timeline_chart.dart';
import '../providers/progress_provider.dart';
import 'progress_panel.dart';
import 'progress_period_selector.dart';

/// Bài tập và bài học theo ngày của kỳ đang chọn: hai đường trên **một** trục,
/// trục đứng ghi số nguyên, trục ngang ghi ngày thưa vừa đủ đọc; chạm một điểm
/// để xem đúng số của ngày đó.
class ProgressTimelineChart extends StatelessWidget {
  const ProgressTimelineChart({super.key, required this.provider, this.now});

  final ProgressProvider provider;

  /// Chỉ test truyền vào để cố định ngày.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final timeline = provider.timeline.isEmpty
        ? const <TimelineData>[]
        : filledTimeline(provider.timeline, period: provider.selectedPeriod, now: now ?? DateTime.now());
    final series = ChartColors.of(context);
    final exercises = timeline.fold<int>(0, (sum, day) => sum + day.exercises);
    final lessons = timeline.fold<int>(0, (sum, day) => sum + day.lessons);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProgressSectionTitle('Biểu đồ học tập', trailing: ProgressPeriodSelector(provider: provider)),
        ProgressPanel(
          child: timeline.isEmpty
              ? SizedBox(
                  height: 200,
                  child: Center(
                    child: Text('Chưa có hoạt động trong kỳ này',
                        style: AppTypography.ui(size: AppTypography.bodySmall, color: CalmColors.of(context).textSecondary)),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Chú giải luôn có (hai chuỗi), kèm tổng của kỳ để màu không phải mang nghĩa một mình.
                    Wrap(
                      spacing: AppSpacing.lg,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _LegendItem(color: series.first, label: 'Bài tập', total: exercises),
                        _LegendItem(color: series.second, label: 'Bài học', total: lessons),
                      ],
                    ),
                    AppGap.md,
                    Semantics(
                      label: 'Biểu đồ đường theo ngày: $exercises bài tập và $lessons bài học trong kỳ',
                      child: SizedBox(height: 220, child: _TimelineLines(timeline: timeline)),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _TimelineLines extends StatelessWidget {
  const _TimelineLines({required this.timeline});

  final List<TimelineData> timeline;

  /// Số nhãn ngày tối đa trên trục ngang.
  static const _maxDateLabels = 6;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final series = ChartColors.of(context);
    final peak = timeline.fold<int>(0, (max, day) {
      final top = day.exercises > day.lessons ? day.exercises : day.lessons;
      return top > max ? top : max;
    });
    // Số nguyên trên trục: đỉnh nhỏ mà để mặc định thì nhãn lặp "0 0 0 1".
    final yInterval = (peak / 4).ceil().clamp(1, 1000000).toDouble();
    final xInterval = (timeline.length / _maxDateLabels).ceil().clamp(1, 1000000).toDouble();
    final axisStyle = AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary);
    final showDots = timeline.length <= 31;

    LineChartBarData line(Color color, int Function(TimelineData day) value) => LineChartBarData(
          spots: [
            for (final (index, day) in timeline.indexed) FlSpot(index.toDouble(), value(day).toDouble()),
          ],
          // Đường gãy, không cong: đường cong vẽ ra những giá trị không có giữa hai ngày.
          isCurved: false,
          color: color,
          barWidth: 2,
          dotData: FlDotData(
            show: showDots,
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 4,
              color: color,
              strokeWidth: 2,
              strokeColor: calm.card,
            ),
          ),
        );

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: (peak == 0 ? 1 : (peak / yInterval).ceil() * yInterval).toDouble(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => FlLine(color: calm.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border(bottom: BorderSide(color: calm.cardBorder)),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: yInterval,
              getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: axisStyle),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: xInterval,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= timeline.length || value != index.toDouble()) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: AppSpacing.xs,
                  // Ngày đầu và ngày cuối nằm sát mép: dồn vào trong cho khỏi tràn ra viền thẻ.
                  fitInside: SideTitleFitInsideData.fromTitleMeta(meta, distanceFromEdge: 0),
                  child: Text(DateFormat('dd/MM').format(timeline[index].dateTime), style: axisStyle),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: calm.textPrimary,
            tooltipRoundedRadius: AppRadius.sm,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${spot.barIndex == 0 ? 'Bài tập' : 'Bài học'}: ${spot.y.toInt()}'
                  '${spot == spots.first ? ' · ${DateFormat('dd/MM').format(timeline[spot.x.toInt()].dateTime)}' : ''}',
                  AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: calm.card),
                ),
            ],
          ),
        ),
        lineBarsData: [
          line(series.first, (day) => day.exercises),
          line(series.second, (day) => day.lessons),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, required this.total});

  final Color color;
  final String label;
  final int total;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 14, height: 3, child: ColoredBox(color: color)),
        AppGap.sm,
        Flexible(
          child: Text('$label · $total',
              style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w600, color: calm.textPrimary)),
        ),
      ],
    );
  }
}
