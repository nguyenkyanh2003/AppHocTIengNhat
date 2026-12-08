import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/progress_outlook.dart';
import 'progress_day_labels.dart';

/// "XP 7 ngày qua": tổng XP to, cột từng ngày trên trục có vạch mục tiêu nét
/// đứt, và số ngày đạt mục tiêu. Chạm một cột để xem số của ngày đó; mặc định
/// hiện số của hôm nay.
class WeekXpCard extends StatefulWidget {
  const WeekXpCard({super.key, required this.week});

  final WeekXp week;

  @override
  State<WeekXpCard> createState() => _WeekXpCardState();
}

class _WeekXpCardState extends State<WeekXpCard> {
  static const double _chartHeight = 112;

  int? _selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final week = widget.week;
    final days = week.days;
    final today = days.length - 1;
    final shown = _selected ?? today;
    final peak = days.fold(week.goalXp, (top, day) => math.max(top, day.xp));
    // Ba vạch chia tròn 5; đỉnh trục luôn chứa được cột cao nhất và vạch mục tiêu.
    final step = math.max(5, ((peak / 3) / 5).ceil() * 5);
    final top = step * 3;
    double heightOf(int value) => value / top * _chartHeight;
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
                child: Text('XP 7 ngày qua',
                    style: AppTypography.ui(size: 14, weight: FontWeight.w800, color: colors.textSecondary)),
              ),
              if (week.goalXp > 0)
                Text('${week.reachedDays}/${days.length} ngày đạt mục tiêu',
                    style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
            ],
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${week.total}'),
              TextSpan(
                text: ' XP',
                style: AppTypography.ui(size: 15, weight: FontWeight.w700, color: colors.textSecondary),
              ),
            ]),
            style: AppTypography.ui(size: 30, weight: FontWeight.w900, color: colors.textPrimary, height: 1.2),
          ),
          const SizedBox(height: 10),
          Semantics(
            label: 'XP theo ngày: ${[
              for (final (index, day) in days.indexed) '${index == today ? 'hôm nay' : weekdayShort(day.date)} ${day.xp}',
            ].join(', ')}${week.goalXp > 0 ? '. Mục tiêu ${week.goalXp} XP mỗi ngày' : ''}',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: _chartHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var tick = 0; tick <= 3; tick++)
                        Positioned(
                          right: 0,
                          bottom: heightOf(step * tick) - 7,
                          child: Text('${step * tick}', style: caption),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: _chartHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (var tick = 1; tick <= 3; tick++)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: heightOf(step * tick),
                                child: Divider(height: 1, thickness: 1, color: colors.border.withValues(alpha: 0.6)),
                              ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Divider(height: 1, thickness: 1, color: colors.border),
                            ),
                            if (week.goalXp > 0) ...[
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: heightOf(week.goalXp),
                                child: DashedRule(color: colors.textSecondary, thickness: 1.5),
                              ),
                              Positioned(
                                right: 0,
                                bottom: heightOf(week.goalXp) + 3,
                                child: ColoredBox(
                                  color: colors.surface,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: Text('mục tiêu ${week.goalXp}',
                                        style: AppTypography.ui(
                                            size: 11, weight: FontWeight.w800, color: colors.textSecondary)),
                                  ),
                                ),
                              ),
                            ],
                            Positioned.fill(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final (index, day) in days.indexed)
                                    Expanded(
                                      child: _Bar(
                                        height: heightOf(day.xp),
                                        value: index == shown ? '${day.xp}' : null,
                                        dimmed: _selected != null && index != _selected,
                                        color: colors.chartXp,
                                        onTap: () => setState(() => _selected = _selected == index ? null : index),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final (index, day) in days.indexed)
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  index == today ? 'Nay' : weekdayShort(day.date),
                                  style: index == today
                                      ? caption.copyWith(fontWeight: FontWeight.w900, color: colors.textPrimary)
                                      : caption,
                                ),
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
        ],
      ),
    );
  }
}

/// Một cột: rộng 60% ô (tối đa 22), bo hai góc trên, số nổi ngay trên đỉnh.
class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.value, required this.dimmed, required this.color, this.onTap});

  final double height;
  final String? value;
  final bool dimmed;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            const SizedBox.expand(),
            AnimatedOpacity(
              duration: AppDurations.fast,
              opacity: dimmed ? 0.45 : 1,
              child: Container(
                width: math.min(22, constraints.maxWidth * 0.6),
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
            ),
            if (value != null)
              Positioned(
                bottom: height + 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(4)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Text(value!,
                        style: AppTypography.ui(size: 12, weight: FontWeight.w900, color: colors.textPrimary)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
