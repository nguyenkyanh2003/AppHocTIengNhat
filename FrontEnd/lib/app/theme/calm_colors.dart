import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Tông màu của từng ô ở "Góc học tập" trên Trang chủ.
enum StudyCornerTone { lesson, vocabulary, kanji, exercise, jlpt, listening, notebook, hanviet }

/// Bảng màu dịu (xem [AppPalette]) theo chế độ sáng / tối.
///
/// Đăng ký trong `ThemeData.extensions`, đọc bằng [CalmColors.of]. Chế độ sáng
/// dùng đúng mã màu của bản thiết kế; chế độ tối dùng bề mặt tối sẵn có của app
/// (để Trang chủ không lệch tông với các màn khác) và làm sáng các màu nhấn để
/// chữ vẫn đạt tương phản ≥ 4.5:1 (xem `test/calm_colors_test.dart`).
@immutable
class CalmColors extends ThemeExtension<CalmColors> {
  const CalmColors({
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.green,
    required this.onGreen,
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.reminder,
    required this.onReminderMuted,
    required this.sage,
    required this.today,
    required this.warm,
    required this.accent,
    required this.accentSoft,
    required this.streakCard,
    required this.streakIconBg,
    required this.streakIcon,
    required this.streakValue,
    required this.streakLabel,
    required this.xpCard,
    required this.xpIconBg,
    required this.xpIcon,
    required this.xpValue,
    required this.xpLabel,
    required this.notificationDot,
    required this.kanjiTile,
    required this.tagGreenBg,
    required this.tagGreen,
    required this.navInactive,
    required this.tiles,
  });

  final Color background;
  final Color card;
  final Color cardBorder;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;

  /// Sage đậm của hành động chính (nút "Tiếp tục học", logo); chữ trên đó là
  /// [onGreen].
  final Color green;
  final Color onGreen;

  /// Nền sương (Mist Green) của khối "Tiếp tục học"; chữ chính [onHero], nhãn
  /// và dòng phụ [onHeroMuted].
  final Color hero;
  final Color onHero;
  final Color onHeroMuted;

  /// Nền hồng phấn (Dusty Rose) của lời nhắc ôn tập; dòng phụ [onReminderMuted],
  /// chữ chính dùng [textPrimary].
  final Color reminder;
  final Color onReminderMuted;

  /// Sage gốc: vòng mục tiêu, ngày đã học trên lịch tuần.
  final Color sage;

  /// Đất nung đánh dấu hôm nay trên lịch tuần.
  final Color today;

  /// Điểm nhấn ấm: phần đã học của thanh tiến độ, mặt trời trong hình minh hoạ.
  final Color warm;

  /// Sage của hành động, liên kết, mục đang chọn; [accentSoft] là nền nhạt.
  final Color accent;
  final Color accentSoft;

  final Color streakCard;
  final Color streakIconBg;
  final Color streakIcon;
  final Color streakValue;
  final Color streakLabel;

  final Color xpCard;
  final Color xpIconBg;
  final Color xpIcon;
  final Color xpValue;
  final Color xpLabel;

  final Color notificationDot;
  final Color kanjiTile;
  final Color tagGreenBg;
  final Color tagGreen;
  final Color navInactive;

  /// Màu chữ Hán đại diện từng ô "Góc học tập" (ô nền [card]).
  final Map<StudyCornerTone, Color> tiles;

  static const light = CalmColors(
    background: AppPalette.background,
    card: AppPalette.card,
    cardBorder: AppPalette.cardBorder,
    divider: AppPalette.divider,
    textPrimary: AppPalette.textPrimary,
    textSecondary: AppPalette.textSecondary,
    green: AppPalette.green,
    onGreen: Colors.white,
    hero: AppPalette.mist,
    onHero: AppPalette.textPrimary,
    onHeroMuted: AppPalette.tagGreen,
    reminder: AppPalette.dustyRose,
    onReminderMuted: AppPalette.onDustyRose,
    sage: AppPalette.sage,
    today: AppPalette.terracottaDeep,
    warm: AppPalette.warm,
    accent: AppPalette.purple,
    accentSoft: AppPalette.purpleSoft,
    streakCard: AppPalette.streakCard,
    streakIconBg: AppPalette.streakIconBg,
    streakIcon: AppPalette.streakIcon,
    streakValue: AppPalette.streakValue,
    streakLabel: AppPalette.streakLabel,
    xpCard: AppPalette.xpCard,
    xpIconBg: AppPalette.xpIconBg,
    xpIcon: AppPalette.xpIcon,
    xpValue: AppPalette.xpValue,
    xpLabel: AppPalette.xpLabel,
    notificationDot: AppPalette.notificationDot,
    kanjiTile: AppPalette.kanjiTile,
    tagGreenBg: AppPalette.tagGreenBg,
    tagGreen: AppPalette.tagGreen,
    navInactive: AppPalette.navInactive,
    tiles: {
      StudyCornerTone.lesson: AppPalette.lessonFg,
      StudyCornerTone.vocabulary: AppPalette.vocabularyFg,
      StudyCornerTone.kanji: AppPalette.kanjiFg,
      StudyCornerTone.exercise: AppPalette.exerciseFg,
      StudyCornerTone.jlpt: AppPalette.jlptFg,
      StudyCornerTone.listening: AppPalette.listeningFg,
      StudyCornerTone.notebook: AppPalette.notebookFg,
      StudyCornerTone.hanviet: AppPalette.hanvietFg,
    },
  );

  static final dark = CalmColors(
    background: AppColors.darkBackground,
    card: AppColors.darkSurface,
    cardBorder: AppColors.darkBorder,
    divider: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    green: AppPalette.green,
    onGreen: Colors.white,
    hero: AppColors.darkPrimarySoft,
    onHero: AppColors.darkTextPrimary,
    onHeroMuted: const Color(0xFFB9D3B5),
    reminder: const Color(0xFF3A2E2A),
    onReminderMuted: const Color(0xFFD8C3BA),
    sage: const Color(0xFF8FAE8F),
    today: const Color(0xFFE39A85),
    warm: AppPalette.warm,
    accent: AppColors.darkPrimary,
    accentSoft: AppColors.darkPrimarySoft,
    streakCard: const Color(0xFF3A2A24),
    streakIconBg: const Color(0xFF553A30),
    streakIcon: const Color(0xFFE7A48E),
    streakValue: const Color(0xFFF6D9CD),
    streakLabel: const Color(0xFFDDB5A6),
    xpCard: const Color(0xFF352E22),
    xpIconBg: const Color(0xFF52462F),
    xpIcon: const Color(0xFFE0C38F),
    xpValue: const Color(0xFFF3E3C2),
    xpLabel: const Color(0xFFD6C29A),
    notificationDot: const Color(0xFFE39A85),
    kanjiTile: AppColors.darkSurfaceVariant,
    tagGreenBg: AppColors.darkPrimarySoft,
    tagGreen: const Color(0xFFB9D3B5),
    navInactive: AppColors.darkTextSecondary,
    tiles: {
      for (final entry in light.tiles.entries)
        entry.key: Color.lerp(entry.value, Colors.white, 0.55)!,
    },
  );

  static CalmColors of(BuildContext context) => Theme.of(context).extension<CalmColors>() ?? light;

  @override
  CalmColors copyWith() => this;

  /// Chỉ có hai bộ màu cố định, không cần nội suy từng màu khi đổi chế độ.
  @override
  CalmColors lerp(covariant CalmColors? other, double t) => t < 0.5 || other == null ? this : other;
}
