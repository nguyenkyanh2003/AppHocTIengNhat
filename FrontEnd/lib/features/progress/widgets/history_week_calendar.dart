import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../streaks/models/user_streak.dart';
import 'progress_panel.dart';

class HistoryWeekCalendar extends StatelessWidget {
  const HistoryWeekCalendar({super.key, required this.streak});

  final UserStreak streak;

  static const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final format = DateFormat('dd/MM/yyyy');
    final activityDates = streak.activityDates;

    final calm = CalmColors.of(context);
    return ProgressPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(
                'Lịch học tuần này',
                style: AppTypography.ui(
                    size: AppTypography.body,
                    weight: FontWeight.w800,
                    color: calm.textPrimary),
              ),
              Text(
                '${format.format(monday)} - ${format.format(sunday)}',
                style: AppTypography.ui(
                    size: AppTypography.caption, color: calm.textSecondary),
              ),
            ],
          ),
          AppGap.lg,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final date =
                  DateTime(monday.year, monday.month, monday.day + index);
              final hasActivity = activityDates.any((d) =>
                  d.year == date.year &&
                  d.month == date.month &&
                  d.day == date.day);
              final isToday = date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
              return Flexible(
                child: _DayCell(
                  weekday: _weekdays[index],
                  day: date.day,
                  hasActivity: hasActivity,
                  isToday: isToday,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.weekday,
    required this.day,
    required this.hasActivity,
    required this.isToday,
  });

  final String weekday;
  final int day;
  final bool hasActivity;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Semantics(
      label:
          '$weekday ngày $day${hasActivity ? ', đã học' : ''}${isToday ? ', hôm nay' : ''}',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(weekday,
              style: AppTypography.ui(
                  size: AppTypography.caption, color: calm.textSecondary)),
          AppGap.sm,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 40),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
                decoration: BoxDecoration(
                  color: hasActivity ? calm.green : calm.background,
                  borderRadius: AppRadius.smAll,
                  // Cùng vòng đất nung với ô "hôm nay" ở Trang chủ.
                  border:
                      isToday ? Border.all(color: calm.today, width: 2) : null,
                ),
                child: Center(
                  child: hasActivity
                      ? Icon(Icons.check, color: calm.onGreen, size: 18)
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$day',
                            style: AppTypography.ui(
                              size: AppTypography.caption,
                              weight:
                                  isToday ? FontWeight.w800 : FontWeight.w400,
                              color: isToday
                                  ? calm.textPrimary
                                  : calm.textSecondary,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
