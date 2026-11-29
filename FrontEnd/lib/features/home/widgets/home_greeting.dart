import 'package:flutter/material.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Lời chào đầu Trang chủ: lời chào tiếng Nhật theo buổi kèm ngày, "Chào buổi
/// sáng, {tên}", một dòng khích lệ, và mèo Yuzu vẫy tay bên phải.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.name, required this.now});

  /// Tên hiển thị; `null` khi hồ sơ chưa có tên thì chỉ chào.
  final String? name;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final l10n = AppLocalizations.of(context);
    final period = greetingPeriod(now);
    final greeting = switch (period) {
      GreetingPeriod.morning => l10n.greetingMorning,
      GreetingPeriod.afternoon => l10n.greetingAfternoon,
      GreetingPeriod.evening => l10n.greetingEvening,
    };
    final japanese = switch (period) {
      GreetingPeriod.morning => 'おはよう',
      GreetingPeriod.afternoon => 'こんにちは',
      GreetingPeriod.evening => 'こんばんは',
    };
    final trimmed = name?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: japanese,
                      style: AppTypography.japaneseReading(color: calm.today)
                          .copyWith(fontSize: 13, letterSpacing: 1),
                    ),
                    TextSpan(text: '  ·  ${homeDateLine(l10n.locale.languageCode, now)}'),
                  ]),
                  style: AppTypography.ui(size: 13, color: calm.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  trimmed == null || trimmed.isEmpty ? greeting : '$greeting, $trimmed',
                  style: AppTypography.ui(
                      size: 26, weight: FontWeight.w800, color: calm.textPrimary, height: 1.25, letterSpacing: -0.2),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.homeJourney,
                  style: AppTypography.ui(size: 15, color: calm.textSecondary, height: 1.45),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        const YuzuMascot(size: 112, semanticLabel: 'Mèo Yuzu đang vẫy chào'),
      ],
    );
  }
}

/// "Thứ Bảy, 29 tháng 11" / "Saturday, 29 Nov" / "11月29日(土)".
String homeDateLine(String languageCode, DateTime now) {
  final weekday = now.weekday - 1;
  return switch (languageCode) {
    'en' => '${const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][weekday]}, '
        '${now.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][now.month - 1]}',
    'ja' => '${now.month}月${now.day}日(${const ['月', '火', '水', '木', '金', '土', '日'][weekday]})',
    _ => '${const ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'][weekday]}, '
        '${now.day} tháng ${now.month}',
  };
}

enum GreetingPeriod { morning, afternoon, evening }

/// Sáng 5:00–10:59, chiều 11:00–17:59, còn lại là tối (kể cả sau nửa đêm).
GreetingPeriod greetingPeriod(DateTime now) => switch (now.hour) {
      >= 5 && < 11 => GreetingPeriod.morning,
      >= 11 && < 18 => GreetingPeriod.afternoon,
      _ => GreetingPeriod.evening,
    };
