import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/progress_outlook.dart';
import 'progress_day_labels.dart';

/// "Thẻ đến hạn 7 ngày tới": cột nghệ từng ngày và một câu gợi ý san tải —
/// ngày nặng nhất là ngày nào, ôn bớt từ hôm trước để ngày đó nhẹ đi.
class ReviewForecastCard extends StatelessWidget {
  const ReviewForecastCard({super.key, required this.forecast});

  final ReviewForecast forecast;

  static const double _chartHeight = 76;
  static const double _valueRoom = 18;

  /// Câu gợi ý dưới tiêu đề. Ngày đầu là hôm nay (gồm cả thẻ quá hạn).
  static String advice(ReviewForecast forecast) {
    final days = forecast.days;
    if (forecast.total == 0) return 'Bảy ngày tới chưa có thẻ nào đến hạn.';
    var heaviest = 0;
    for (var index = 1; index < days.length; index++) {
      if (days[index].count > days[heaviest].count) heaviest = index;
    }
    if (heaviest == 0) return 'Hôm nay nhiều thẻ nhất — ôn sớm là các ngày sau nhẹ hẳn.';
    final name = weekdayName(days[heaviest].date);
    final before = heaviest == 1 ? 'hôm nay' : 'hôm ${weekdayName(days[heaviest - 1].date)}';
    return '${name[0].toUpperCase()}${name.substring(1)} nặng nhất. Ôn thêm vài thẻ $before cho nhẹ.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final days = forecast.days;
    final peak = math.max(1, days.fold(0, (top, day) => math.max(top, day.count)));
    const barRoom = _chartHeight - _valueRoom;
    final caption = AppTypography.ui(size: 11, weight: FontWeight.w700, color: colors.textSecondary);

    return CozyPanel(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text('Thẻ đến hạn 7 ngày tới',
                    style: AppTypography.ui(size: 14, weight: FontWeight.w800, color: colors.textSecondary)),
              ),
              Text('${forecast.total} thẻ',
                  style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textPrimary)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(advice(forecast),
              style: AppTypography.ui(size: 13, color: colors.textSecondary, height: 1.4)),
          const SizedBox(height: 10),
          Semantics(
            label: 'Thẻ đến hạn theo ngày: ${[
              for (final (index, day) in days.indexed) '${index == 0 ? 'hôm nay' : weekdayShort(day.date)} ${day.count}',
            ].join(', ')}',
            excludeSemantics: true,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border))),
                  child: SizedBox(
                    height: _chartHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final day in days)
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final height = day.count / peak * barRoom;
                                return Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    const SizedBox.expand(),
                                    Container(
                                      width: math.min(22, constraints.maxWidth * 0.6),
                                      height: height,
                                      decoration: BoxDecoration(
                                        color: colors.chartDue,
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                      ),
                                    ),
                                    // Số nổi trên đỉnh cột; chữ phóng to thì tràn lên khoảng trống phía trên.
                                    Positioned(
                                      bottom: height + 3,
                                      child: Text('${day.count}',
                                          style: AppTypography.ui(
                                              size: 11, weight: FontWeight.w800, color: colors.textPrimary)),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final (index, day) in days.indexed)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(index == 0 ? 'Nay' : weekdayShort(day.date), style: caption),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
