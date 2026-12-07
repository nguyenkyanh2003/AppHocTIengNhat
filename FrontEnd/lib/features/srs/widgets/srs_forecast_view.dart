import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/srs_card.dart';

/// Lịch ôn tuần tới, ở cuối phiên: ôn xong hôm nay thì biết mai và mấy hôm
/// sau còn bao nhiêu thẻ — vòng ôn khép lại thay vì dừng ở "xong".
///
/// Một chuỗi số nên một màu, không chú giải; tiêu đề đã nói nó là gì. Chỉ ghi
/// số trên cột hôm nay và cột cao nhất, các cột khác đọc qua tooltip và trình
/// đọc màn hình.
class SrsForecastView extends StatelessWidget {
  const SrsForecastView({super.key, required this.forecast});

  final SrsForecast forecast;

  static const double _barMaxHeight = 72;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final days = forecast.days;
    final peak = days.fold(0, (most, day) => math.max(most, day.count));
    final peakIndex = days.indexWhere((day) => day.count == peak);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Sắp tới', style: textTheme.titleSmall),
        AppGap.xs,
        Text(
          forecast.next24h == 0
              ? '24 giờ tới không có thẻ mới đến hạn.'
              : '24 giờ tới có thêm ${forecast.next24h} thẻ đến hạn.',
          style: textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
        ),
        AppGap.md,
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (index, day) in days.indexed)
              Expanded(
                child: _DayBar(
                  count: day.count,
                  fraction: peak == 0 ? 0 : day.count / peak,
                  shortLabel: _shortLabel(index, day.date),
                  fullLabel: _fullLabel(index, day.date),
                  showCount: day.count > 0 && (index == 0 || index == peakIndex),
                  maxHeight: _barMaxHeight,
                ),
              ),
          ],
        ),
      ],
    );
  }

  static String _weekday(DateTime date) => date.weekday == DateTime.sunday ? 'CN' : 'T${date.weekday + 1}';

  static String _shortLabel(int index, DateTime date) => switch (index) {
        0 => 'Nay',
        1 => 'Mai',
        _ => _weekday(date),
      };

  static String _fullLabel(int index, DateTime date) => switch (index) {
        0 => 'Hôm nay',
        1 => 'Ngày mai',
        _ => date.weekday == DateTime.sunday
            ? 'Chủ nhật ${date.day}/${date.month}'
            : 'Thứ ${date.weekday + 1} ${date.day}/${date.month}',
      };
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.count,
    required this.fraction,
    required this.shortLabel,
    required this.fullLabel,
    required this.showCount,
    required this.maxHeight,
  });

  final int count;
  final double fraction;
  final String shortLabel;
  final String fullLabel;
  final bool showCount;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final label = '$fullLabel: $count thẻ';

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCount)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$count', style: textTheme.labelSmall?.copyWith(color: colors.textPrimary)),
                ),
              AppGap.xs,
              Container(
                // Ngày không có thẻ vẫn có một vạch mảnh để trục đọc liền.
                height: count == 0 ? 2 : math.max(AppSpacing.xs, fraction * maxHeight),
                decoration: BoxDecoration(
                  color: count == 0 ? colors.border : colors.primary,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.xs)),
                ),
              ),
              AppGap.xs,
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(shortLabel, style: textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
