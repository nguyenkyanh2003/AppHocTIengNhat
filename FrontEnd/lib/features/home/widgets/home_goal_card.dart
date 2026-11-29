import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../streaks/models/user_streak.dart';
import 'home_layout.dart';

/// Thẻ mục tiêu hôm nay: vòng XP hôm nay so với mục tiêu, kèm chuỗi ngày học
/// và tổng XP. Chạm để mở màn chuỗi ngày.
///
/// `streak == null` (đang tải, lỗi mạng) thì vòng rỗng và số là dấu gạch, không
/// hiện 0 — 0 là một kết luận.
class HomeGoalCard extends StatelessWidget {
  const HomeGoalCard({super.key, required this.streak});

  final UserStreak? streak;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final l10n = AppLocalizations.of(context);
    final goal = streak?.dailyGoal;

    final headline = switch (goal) {
      null => l10n.homeGoalTitle,
      final goal when goal.reached => l10n.homeGoalDone,
      final goal => l10n.homeGoalLeft(goal.remainingXp),
    };
    final streakText = streak == null ? '—' : '${streak!.currentStreak} ${l10n.days}';
    final xpText = streak == null ? '—' : '${formatThousands(streak!.totalXP)} ${l10n.xp}';

    return Material(
      color: calm.card,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll, side: BorderSide(color: calm.cardBorder)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/streak'),
        child: Padding(
          padding: const EdgeInsets.all(HomeLayout.gutter),
          child: Row(
            children: [
              _GoalRing(goal: goal),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.homeGoalTitle.toUpperCase(),
                      style: AppTypography.ui(
                          size: 12, weight: FontWeight.w700, color: calm.textSecondary, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                          size: 18, weight: FontWeight.w800, color: calm.textPrimary, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        _Stat(
                          icon: Icons.local_fire_department_outlined,
                          iconColor: calm.streakIcon,
                          text: streakText,
                          semantics: '${l10n.streakRun}: $streakText',
                        ),
                        _Stat(
                          icon: Icons.star_outline_rounded,
                          iconColor: calm.xpIcon,
                          text: xpText,
                          semantics: '${l10n.experience}: $xpText',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vòng XP hôm nay / mục tiêu, chạy từ 0 tới giá trị thật khi hiện ra.
class _GoalRing extends StatelessWidget {
  const _GoalRing({required this.goal});

  final DailyGoalProgress? goal;

  static const double _size = 68;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final goal = this.goal;

    return Semantics(
      label: goal == null ? null : 'XP hôm nay ${goal.todayXp} trên ${goal.targetXp}',
      child: SizedBox.square(
        dimension: _size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: goal?.ratio ?? 0),
          duration: AppDurations.slow,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => CustomPaint(
            painter: _RingPainter(value: value, track: calm.hero, fill: calm.accent),
            child: Center(
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      goal == null ? '—' : '${goal.todayXp}',
                      style: AppTypography.ui(
                          size: 17, weight: FontWeight.w800, color: calm.textPrimary, height: 1.1),
                    ),
                    Text(
                      goal == null ? 'XP' : '/${goal.targetXp} XP',
                      style: AppTypography.ui(size: 10, weight: FontWeight.w600, color: calm.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  static const double _stroke = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arc = rect.deflate(_stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, 0, 2 * math.pi, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(arc, -math.pi / 2, 2 * math.pi * value, false, paint..color = fill);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.track != track || old.fill != fill;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.iconColor, required this.text, required this.semantics});

  final IconData icon;
  final Color iconColor;
  final String text;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 4),
          Text(text, style: AppTypography.ui(size: 13, weight: FontWeight.w600, color: calm.textSecondary)),
        ],
      ),
    );
  }
}

/// Số có dấu chấm ngăn hàng nghìn kiểu Việt Nam: 1073 → "1.073".
String formatThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
