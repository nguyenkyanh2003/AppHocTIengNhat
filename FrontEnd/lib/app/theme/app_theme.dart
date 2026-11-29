import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'calm_colors.dart';
import 'app_typography.dart';

/// Theme của ứng dụng, lắp từ token trong [AppColors], [AppSpacing], [AppRadius]
/// và thang chữ trong [AppTypography].
///
/// Các hằng số màu ở đây là alias giữ lại cho code cũ; code mới đọc màu theo chế
/// độ sáng / tối từ `context.colors`.
class AppTheme {
  // Màu sắc chính
  static const Color primaryColor = AppColors.primary;
  static const Color secondaryColor = AppColors.secondary;
  static const Color accentColor = AppColors.accent;
  static const Color errorColor = AppColors.error;
  static const Color warningColor = AppColors.warning;

  // Màu nền
  static const Color backgroundColor = AppColors.background;
  static const Color surfaceColor = AppColors.surface;
  static const Color cardColor = AppColors.surface;

  // Màu chữ
  static const Color textPrimaryColor = AppColors.textPrimary;
  static const Color textSecondaryColor = AppColors.textSecondary;
  static const Color textDisabledColor = AppColors.textDisabled;

  // Màu cho từng tính năng
  static const Color vocabularyColor = AppColors.vocabulary;
  static const Color grammarColor = AppColors.grammar;
  static const Color kanjiColor = AppColors.kanji;
  static const Color lessonColor = AppColors.lesson;
  static const Color exerciseColor = AppColors.exercise;
  static const Color jlptColor = AppColors.jlpt;
  static const Color notebookColor = AppColors.notebook;
  static const Color newsColor = AppColors.news;
  static const Color groupColor = AppColors.group;
  static const Color progressColor = AppColors.progress;

  // Màu cấp độ JLPT
  static const Map<String, Color> jlptLevelColors = AppColors.jlptLevels;

  static ThemeData get lightTheme => _build(
        brightness: Brightness.light,
        background: AppColors.background,
        surface: AppColors.surface,
        surfaceVariant: AppColors.surfaceVariant,
        border: AppColors.border,
        textPrimary: AppColors.textPrimary,
        textSecondary: AppColors.textSecondary,
        appBarBackground: AppColors.background,
        appBarForeground: AppColors.textPrimary,
        snackBarBackground: AppColors.textPrimary,
        calm: CalmColors.light,
        colors: AppThemeColors.light,
      );

  static ThemeData get darkTheme => _build(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        surfaceVariant: AppColors.darkSurfaceVariant,
        border: AppColors.darkBorder,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        appBarBackground: AppColors.darkBackground,
        appBarForeground: AppColors.darkTextPrimary,
        snackBarBackground: AppColors.darkSurfaceVariant,
        calm: CalmColors.dark,
        colors: AppThemeColors.dark,
      );

  /// Một định nghĩa duy nhất cho cả hai chế độ: chỉ bảng màu đổi, còn cỡ chữ,
  /// bo góc và khoảng cách giữ nguyên để hai chế độ không lệch nhau.
  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceVariant,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required Color appBarBackground,
    required Color appBarForeground,
    required Color snackBarBackground,
    required CalmColors calm,
    required AppThemeColors colors,
  }) {
    // Thanh điều hướng chính theo bảng màu Cozy: nền thẻ, mục đang chọn là
    // viên thuốc sương (Mist Green), chữ Nunito Sans. Dùng chung cho thanh dưới
    // (điện thoại) và rail (màn rộng) để hai kiểu không lệch nhau.
    WidgetStateProperty<T> bySelection<T>(T selected, T other) =>
        WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? selected : other);
    final navLabel = bySelection(
      AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: calm.accent),
      AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w500, color: calm.navInactive),
    );

    // Mặt chữ mặc định cho mọi `TextStyle` không tự đặt font (nút, tiêu đề
    // thanh trên, hộp thoại...), để không chỗ nào rơi về Roboto.
    final baseFont = AppTypography.ui(size: AppTypography.body);

    return ThemeData(
      useMaterial3: true,
      fontFamily: baseFont.fontFamily,
      fontFamilyFallback: baseFont.fontFamilyFallback,
      extensions: [calm, colors],
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: calm.card,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        indicatorColor: calm.accentSoft,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: navLabel,
        iconTheme: bySelection(
          IconThemeData(size: 24, color: calm.accent),
          IconThemeData(size: 24, color: calm.navInactive),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: calm.card,
        indicatorColor: calm.accentSoft,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(size: 24, color: calm.accent),
        unselectedIconTheme: IconThemeData(size: 24, color: calm.navInactive),
        selectedLabelTextStyle: navLabel.resolve({WidgetState.selected}),
        unselectedLabelTextStyle: navLabel.resolve({}),
      ),
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: colors.primary,
        onPrimary: colors.isDark ? AppColors.darkOnPrimary : Colors.white,
        secondary: AppColors.secondary,
        error: colors.error,
        surface: surface,
        brightness: brightness,
      ),
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      textTheme: AppTypography.textTheme(
        primary: textPrimary,
        secondary: textSecondary,
      ),
      // Thanh trên cùng liền màu với nền giấy, chữ mực đậm: đầu trang nhẹ như
      // trang sổ, màu thương hiệu để dành cho thứ bấm được. Nội dung cuộn
      // xuống dưới thì hiện một đường kẻ mảnh để tách hai lớp.
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: appBarForeground,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        centerTitle: true,
        titleTextStyle: AppTypography.ui(
          size: AppTypography.subtitle,
          weight: FontWeight.w800,
          color: appBarForeground,
        ),
        iconTheme: IconThemeData(color: appBarForeground),
      ),
      // Thẻ phẳng viền mảnh như giấy dán trên sổ, không bóng xám.
      cardTheme: CardTheme(
        color: surface,
        elevation: AppElevation.none,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: border),
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: AppElevation.none,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          minimumSize: const Size(64, 48),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700),
        ).copyWith(
          // Nút bị khoá thì viền mờ cùng chữ, không giữ màu thương hiệu như còn bấm được.
          side: WidgetStateProperty.resolveWith((states) => BorderSide(
                color: states.contains(WidgetState.disabled) ? colors.border : colors.primary,
                width: 1.5,
              )),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
        labelStyle: AppTypography.ui(size: AppTypography.bodySmall, color: textSecondary),
        floatingLabelStyle: AppTypography.ui(size: AppTypography.body, color: colors.primary),
        hintStyle: AppTypography.ui(size: AppTypography.bodySmall, color: textSecondary),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: colors.primary,
        unselectedItemColor: textSecondary,
        selectedLabelStyle: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700),
        unselectedLabelStyle: AppTypography.ui(size: AppTypography.caption),
        type: BottomNavigationBarType.fixed,
        elevation: AppElevation.high,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: AppElevation.medium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: colors.primary.withValues(alpha: 0.2),
        disabledColor: border,
        labelStyle:
            AppTypography.ui(size: AppTypography.caption, color: textPrimary),
        // Nền chip đang chọn là màu nhạt, chữ trắng trên đó gần như không đọc được.
        secondaryLabelStyle: AppTypography.ui(size: AppTypography.caption, color: colors.primaryStrong),
        checkmarkColor: colors.primaryStrong,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.high,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: textPrimary),
        contentTextStyle: AppTypography.ui(size: AppTypography.bodySmall, color: textSecondary, height: 1.5),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: textPrimary, size: 24),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        minLeadingWidth: 40,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBarBackground,
        contentTextStyle: AppTypography.ui(size: AppTypography.bodySmall, color: Colors.white),
        // Nền snackbar tối ở cả hai chế độ, nên nút hành động dùng sage sáng cho
        // cả hai; mặc định `inversePrimary` của chế độ tối chìm vào nền.
        actionTextColor: AppColors.darkPrimary,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),
    );
  }

  /// Lấy màu theo tên tính năng
  static Color getFeatureColor(String feature) {
    switch (feature.toLowerCase()) {
      case 'vocabulary':
        return AppColors.vocabulary;
      case 'grammar':
        return AppColors.grammar;
      case 'kanji':
        return AppColors.kanji;
      case 'lesson':
        return AppColors.lesson;
      case 'exercise':
        return AppColors.exercise;
      case 'jlpt':
        return AppColors.jlpt;
      case 'notebook':
        return AppColors.notebook;
      case 'news':
        return AppColors.news;
      case 'group':
        return AppColors.group;
      case 'progress':
        return AppColors.progress;
      default:
        return AppColors.primary;
    }
  }

  /// Lấy màu theo cấp độ JLPT
  static Color getJlptLevelColor(String level) =>
      AppColors.jlptLevels[level.toUpperCase()] ?? AppColors.primary;
}
