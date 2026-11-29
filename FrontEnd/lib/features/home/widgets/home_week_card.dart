import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../streaks/models/day_key.dart';
import '../../streaks/models/user_streak.dart';

/// Trạng thái một ngày trên lịch tuần của Trang chủ.
enum WeekDayState { studied, today, other }

/// Bảy ngày Thứ Hai → Chủ Nhật của tuần chứa [now] (giờ Việt Nam), mỗi ngày kèm
/// khoá `YYYY-MM-DD` và đã học hay chưa.
///
/// Ngày học lấy từ `activity_dates` của server; hôm nay còn tính thêm
/// `studied_today` vì lịch có thể chưa kịp ghi lượt học vừa xong.
List<({String key, int day, WeekDayState state})> weekOf(UserStreak streak, DateTime now) {
  final todayKey = vietnamDayKey(now);
  final today = parseDayKey(todayKey);
  final mondayKey = addDaysToKey(todayKey, -(today.weekday - 1));
  final studied = {for (final date in streak.activityDates) vietnamDayKey(date)};
  if (streak.studiedToday) studied.add(todayKey);

  return List.generate(7, (i) {
    final key = addDaysToKey(mondayKey, i);
    final state = studied.contains(key)
        ? WeekDayState.studied
        : key == todayKey
            ? WeekDayState.today
            : WeekDayState.other;
    return (key: key, day: parseDayKey(key).day, state: state);
  });
}

/// Lịch tuần này: ngày đã học có dấu tích trên nền sương, hôm nay khoanh đất
/// nung. Chạm để mở lịch học đầy đủ.
class HomeWeekCard extends StatelessWidget {
  const HomeWeekCard({super.key, required this.streak, required this.now});

  final UserStreak streak;
  final DateTime now;

  static const _labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final l10n = AppLocalizations.of(context);
    final days = weekOf(streak, now);
    final todayKey = vietnamDayKey(now);
    final studiedCount = days.where((d) => d.state == WeekDayState.studied).length;

    return Material(
      color: calm.card,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll, side: BorderSide(color: calm.cardBorder)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/streak/calendar'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(l10n.homeWeek,
                          style: AppTypography.ui(size: 18, weight: FontWeight.w800, color: calm.textPrimary)),
                    ),
                    Text(l10n.homeWeekCount(studiedCount),
                        style: AppTypography.ui(size: 13, color: calm.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: _DayCell(
                        label: _labels[i],
                        day: days[i].day,
                        state: days[i].state,
                        isToday: days[i].key == todayKey,
                        isFuture: days[i].key.compareTo(todayKey) > 0,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.day,
    required this.state,
    required this.isToday,
    required this.isFuture,
  });

  final String label;
  final int day;
  final WeekDayState state;
  final bool isToday;
  final bool isFuture;

  static const double _size = 38;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final status = switch (state) {
      WeekDayState.studied => 'đã học',
      WeekDayState.today => 'hôm nay, chưa học',
      WeekDayState.other => isFuture ? 'chưa tới' : 'chưa học',
    };

    final Widget mark = switch (state) {
      WeekDayState.studied => Container(
          decoration: BoxDecoration(
            color: calm.hero,
            shape: BoxShape.circle,
            border: isToday ? Border.all(color: calm.today, width: 2) : null,
          ),
          child: Icon(Icons.check_rounded, size: 20, color: calm.onHeroMuted),
        ),
      WeekDayState.today => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: calm.card,
            shape: BoxShape.circle,
            border: Border.all(color: calm.today, width: 2),
          ),
          child: Text('$day',
              style: AppTypography.ui(size: 14, weight: FontWeight.w800, color: calm.today)),
        ),
      WeekDayState.other => CustomPaint(
          painter: _DashedCircle(color: calm.textSecondary.withValues(alpha: 0.45)),
          child: Center(
            child: Text('$day', style: AppTypography.ui(size: 14, color: calm.textSecondary)),
          ),
        ),
    };

    return Semantics(
      label: '$label ngày $day: $status',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(label,
              style: AppTypography.ui(
                  size: 12, weight: FontWeight.w700, color: isToday ? calm.today : calm.textSecondary)),
          const SizedBox(height: 6),
          SizedBox.square(dimension: _size, child: mark),
        ],
      ),
    );
  }
}

/// Vòng nét đứt cho ngày chưa học / chưa tới: có chỗ cho ngày đó mà không tô
/// màu như một lỗi.
class _DashedCircle extends CustomPainter {
  _DashedCircle({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dashes = 16;
    const sweep = 2 * math.pi / dashes;
    final rect = (Offset.zero & size).deflate(1);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}
