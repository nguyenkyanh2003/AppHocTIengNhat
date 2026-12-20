import 'package:flutter/material.dart';

import '../../shared/widgets/line_icon.dart';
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
  static const Color listeningColor = AppColors.listening;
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
    // Thanh điều hướng chính theo bản thiết kế Japanese Cozy (2026-12-08): nền
    // thẻ, viền trên mảnh, không có viên chỉ báo — mục đang chọn chỉ đổi sang
    // màu sage và chữ đậm hơn. Dùng chung cho thanh dưới (điện thoại) và rail
    // (màn rộng) để hai kiểu không lệch nhau.
    WidgetStateProperty<T> bySelection<T>(T selected, T other) =>
        WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? selected : other);
    final navLabel = bySelection(
      AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.primary),
      AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: textSecondary),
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
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        height: 68,
        indicatorColor: Colors.transparent,
        indicatorShape: const StadiumBorder(),
        overlayColor: WidgetStatePropertyAll(colors.primary.withValues(alpha: 0.06)),
        labelTextStyle: navLabel,
        iconTheme: bySelection(
          IconThemeData(size: 24, color: colors.primary),
          IconThemeData(size: 24, color: textSecondary),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: colors.tint,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(size: 24, color: colors.primary),
        unselectedIconTheme: IconThemeData(size: 24, color: textSecondary),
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
        // Tiêu đề canh trái cạnh nút quay lại, như `CozyTopBar` của các màn
        // theo bản thiết kế, để màn ngoài bản thiết kế không lệch kiểu.
        centerTitle: false,
        titleTextStyle: AppTypography.ui(
          size: AppTypography.subtitle,
          weight: FontWeight.w800,
          color: appBarForeground,
        ),
        iconTheme: IconThemeData(color: appBarForeground),
      ),
      // Nút quay lại / đóng mặc định dùng nét mảnh của bộ icon riêng, cùng nét
      // với `CozyTopBar`.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const LineIcon(CozyIcon.back, size: 24),
        closeButtonIconBuilder: (_) => const LineIcon(CozyIcon.close, size: 22),
      ),
      // Tab như phân mục trong sổ: chữ mực đậm, gạch chân sage bo tròn, đường
      // kẻ mảnh phía dưới thay cho bóng.
      tabBarTheme: TabBarTheme(
        labelColor: textPrimary,
        unselectedLabelColor: textSecondary,
        labelStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800),
        unselectedLabelStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700),
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: colors.primary, width: 3),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: border,
        overlayColor: WidgetStatePropertyAll(colors.primary.withValues(alpha: 0.06)),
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
          backgroundColor: colors.action,
          foregroundColor: colors.onAction,
          elevation: AppElevation.none,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.action,
          foregroundColor: colors.onAction,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800),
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
          foregroundColor: textPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800),
        ).copyWith(
          // Nút phụ theo bản thiết kế: viền màu kẻ 1,5px, chữ mực — để nút chính
          // là thứ duy nhất mang màu sage trên màn.
          side: WidgetStatePropertyAll(BorderSide(color: border, width: 1.5)),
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
        // Mặc định của Material là 12px, một dòng: lỗi nhập sai quá nhỏ để thấy,
        // và câu dài bị cắt đúng phần chỉ cách sửa.
        errorStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.error),
        errorMaxLines: 3,
        helperStyle: AppTypography.ui(size: AppTypography.bodySmall, color: textSecondary),
        helperMaxLines: 3,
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
      // Cùng màu với nút chính (đọc theo chế độ sáng / tối), bóng thấp, bo như
      // thẻ thay cho hình tròn Material.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.action,
        foregroundColor: colors.onAction,
        elevation: AppElevation.low,
        focusElevation: AppElevation.low,
        hoverElevation: AppElevation.medium,
        highlightElevation: AppElevation.low,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        extendedTextStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: bySelection(colors.onAction, textSecondary),
        trackColor: bySelection(colors.action, surfaceVariant),
        trackOutlineColor: bySelection(colors.action, border),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: bySelection(colors.action, Colors.transparent),
        checkColor: WidgetStatePropertyAll(colors.onAction),
        side: BorderSide(color: textSecondary, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(5))),
      ),
      // Nút chọn nhiều đoạn như `CozySegmentTabs`: đoạn đang chọn nền sage nhạt,
      // chữ sage đậm; viền mảnh màu kẻ.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: bySelection(colors.tint, surface),
          foregroundColor: bySelection(colors.primaryStrong, textSecondary),
          iconColor: bySelection(colors.primaryStrong, textSecondary),
          side: WidgetStatePropertyAll(BorderSide(color: border, width: 1.5)),
          textStyle: WidgetStatePropertyAll(
            AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800),
          ),
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadius.mdAll)),
        ),
      ),
      radioTheme: RadioThemeData(fillColor: bySelection(colors.action, textSecondary)),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.medium,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: border),
        ),
        textStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w600, color: textPrimary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: colors.primary.withValues(alpha: 0.2),
        disabledColor: border,
        labelStyle: AppTypography.ui(size: AppTypography.caption, color: textPrimary),
        // Nền chip đang chọn là màu nhạt, chữ trắng trên đó gần như không đọc được.
        secondaryLabelStyle: AppTypography.ui(size: AppTypography.caption, color: colors.primaryStrong),
        checkmarkColor: colors.primaryStrong,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        side: BorderSide(color: border),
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
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        minLeadingWidth: 40,
        iconColor: textSecondary,
        titleTextStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: textPrimary),
        subtitleTextStyle: AppTypography.ui(size: AppTypography.bodySmall - 1, color: textSecondary, height: 1.4),
      ),
      // Thanh tiến độ như `SoftProgressBar`: rãnh giấy kem, hai đầu bo tròn.
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: surfaceVariant,
        borderRadius: AppRadius.pillAll,
        circularTrackColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBarBackground,
        contentTextStyle: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w600, color: Colors.white),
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
      case 'listening':
        return AppColors.listening;
      case 'progress':
        return AppColors.progress;
      default:
        return AppColors.primary;
    }
  }

  /// Lấy màu theo cấp độ JLPT
  static Color getJlptLevelColor(String level) => AppColors.jlptLevels[level.toUpperCase()] ?? AppColors.primary;
}
