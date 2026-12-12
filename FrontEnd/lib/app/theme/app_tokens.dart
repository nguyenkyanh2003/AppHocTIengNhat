import 'package:flutter/material.dart';

export 'app_theme_colors.dart';

/// Design token của ứng dụng.
///
/// Mọi màu, khoảng cách, bo góc và thời lượng animation đều lấy từ đây. Screen
/// và widget không tự đặt `Color(0x...)`, `EdgeInsets.all(17)` hay `Duration`
/// rời rạc — nếu thiếu giá trị nào thì bổ sung token mới ở file này.
abstract final class AppColors {
  // Thương hiệu — bảng màu Japanese Cozy (chốt 2026-11-29): xanh sage, cát ấm,
  // đất nung trên nền giấy kem.
  //
  // Sage gốc #829B83 chỉ đạt 2,9:1 với chữ trắng, nên `primary` là bản sage đậm
  // (5,4:1 với chữ trắng, 4,6:1 khi làm chữ trên [surfaceVariant]). Sage gốc
  // nằm ở [progress] cho thanh tiến độ và trang trí. `accent` chỉ dành cho những
  // gì đo sự tiến bộ của người học (streak, XP) — tách khỏi `primary` để "app
  // đang nói" và "bạn đang tiến bộ" không dùng chung một màu.
  static const Color primary = Color(0xFF56705A);
  static const Color primaryDark = Color(0xFF3F5643);
  static const Color primaryLight = Color(0xFFE6EDE1);
  static const Color secondary = Color(0xFF96533F);
  static const Color accent = Color(0xFFD5B18C);

  // Ngữ nghĩa, kéo về tông đất cho hợp bảng màu: đỏ gạch, xanh lá rêu, vàng nghệ.
  static const Color error = Color(0xFFC25B4A);
  static const Color warning = Color(0xFFD19A4E);
  static const Color success = Color(0xFF6E9A6F);

  /// Nền đặc mang chữ trắng: ba màu ngữ nghĩa gốc chỉ đạt khoảng 2,5–3,9:1.
  /// Ba bản này đạt từ 4,5:1 trở lên ở cả hai chế độ.
  static const Color successStrong = Color(0xFF3F6B46);
  static const Color warningStrong = Color(0xFF8F5B1E);
  static const Color errorStrong = Color(0xFFA8432F);
  static const Color info = Color(0xFF5D7F99);

  // Bề mặt - chế độ sáng: giấy kem (Paper Cream) làm nền, trắng ngà (Soft White)
  // làm thẻ. Ô nhập liệu sáng hơn nền một bậc để vẫn tách khỏi thẻ trắng ngà.
  static const Color background = Color(0xFFF3EBDD);
  static const Color surface = Color(0xFFFFFCF6);
  static const Color surfaceVariant = Color(0xFFF6F0E4);
  static const Color border = Color(0xFFEADFCC);

  // Chữ - chế độ sáng. Warm Gray gốc #77776F chỉ đạt 3,8:1 trên nền kem nên chữ
  // phụ dùng bản đậm hơn.
  static const Color textPrimary = Color(0xFF3F453D);
  static const Color textSecondary = Color(0xFF66665E);
  static const Color textDisabled = Color(0xFF9A9488);

  // Bề mặt - chế độ tối: than ấm ngả xanh rêu, cùng họ với nền kem ban ngày.
  static const Color darkBackground = Color(0xFF1E211D);
  static const Color darkSurface = Color(0xFF282C27);
  // Sáng hơn thẻ nhưng còn đủ tối để chữ phụ trên ô nhập liệu đạt 4.5:1.
  static const Color darkSurfaceVariant = Color(0xFF343A33);
  static const Color darkBorder = Color(0xFF3E453D);

  // Chữ - chế độ tối
  static const Color darkTextPrimary = Color(0xFFEEE9DE);
  static const Color darkTextSecondary = Color(0xFFB3AD9F);
  static const Color darkTextDisabled = Color(0xFF8C8679);

  // Thương hiệu - chế độ tối. `primary` quá tối để làm chữ hay icon trên nền tối,
  // nên ở đó dùng bản sage sáng; làm nền nút có chữ trắng thì vẫn giữ.
  static const Color darkPrimary = Color(0xFFA9C7A6);
  static const Color darkPrimaryStrong = Color(0xFFCFE3CB);
  static const Color darkPrimarySoft = Color(0xFF2F4232);
  static const Color darkOnPrimary = Color(0xFF1B2A1D);
  static const Color darkError = Color(0xFFF0A898);

  // Bổ sung của bản thiết kế Japanese Cozy (2026-12-08).
  /// Nền sương nhạt: ô nhấn, nhãn cấp độ, ô "đang chọn" không viền.
  static const Color tint = Color(0xFFE4EBDF);
  static const Color darkTint = Color(0xFF2E382D);

  /// Nét đứt của thứ chưa tới lượt (bài chưa mở, chữ chưa học).
  static const Color faint = Color(0xFFC9BEAA);
  static const Color darkFaint = Color(0xFF59605A);

  /// Vòng đúng / gạch sai ở chế độ tối: sáng hơn để nổi trên than rêu.
  static const Color darkSuccess = Color(0xFF8DB98E);
  static const Color darkErrorMark = Color(0xFFE3907F);

  // Màu nhận diện từng mảng nội dung: cùng độ dịu như đất, lá, gốm, để các thẻ
  // đứng cạnh nhau không chọi. Làm chữ thì đi qua `context.colors.readable`.
  static const Color vocabulary = Color(0xFFC98773);
  static const Color grammar = Color(0xFF5F8F86);
  static const Color kanji = Color(0xFFB08550);
  static const Color lesson = Color(0xFF6F8F72);
  static const Color exercise = Color(0xFF9A7A9C);
  static const Color jlpt = Color(0xFF6C7A99);
  static const Color notebook = Color(0xFFC2A04E);
  static const Color news = Color(0xFF7C93A8);
  static const Color listening = Color(0xFF5D8A9E);
  static const Color progress = Color(0xFF829B83);

  /// Hai chỉ số học tập: chuỗi ngày là đất nung (Terracotta), XP là cát ấm
  /// (Warm Sand). Cả hai đủ sáng để chữ mực đậm ([ink]) đọc rõ trên nền.
  static const Color streak = Color(0xFFC98773);
  static const Color xp = Color(0xFFD5B18C);

  /// Hai màu dữ liệu: chàm dịu (藍) cho XP, nghệ cho thẻ đến hạn. Tách hẳn khỏi
  /// sage của nút bấm để cột số liệu không trông như một nút; bản tối sáng hơn
  /// để giữ tương phản trên nền than.
  ///
  /// XP chỉ mang **một** màu ở mọi nơi (Tiến độ, Thống kê, Lịch sử học, thanh cấp
  /// ở Chuỗi ngày). Bản chàm cũ #2F6AA8 quá tươi, nằm ngoài bảng màu cozy; bản
  /// này vẫn đạt 4,6:1 trên nền kem và 4,2:1 với viền thẻ.
  static const Color chartXp = Color(0xFF4A6C8C);
  static const Color darkChartXp = Color(0xFF8FAAC2);
  static const Color chartDue = Color(0xFFB8862F);
  static const Color darkChartDue = Color(0xFFC29235);

  /// Băng bảo vệ chuỗi: xanh sương, tách khỏi đất nung của chuỗi để ngày "được
  /// băng che" không bị đọc nhầm thành ngày đã học trên lịch.
  static const Color freeze = Color(0xFF9DB8C9);

  /// Hành động chính ("Tiếp tục học", nút học). Sage đậm, chữ trắng 5,4:1.
  static const Color heroAction = Color(0xFF56705A);

  /// Xám đậm cố định: nền đặc có chữ trắng và màu mặc định của nhãn trạng thái.
  /// Làm chữ thì đi qua `context.colors.readable`.
  static const Color neutral = Color(0xFF5F5F58);

  /// Mực đậm cố định, dùng trên nền màu không đổi theo chế độ (đất nung chuỗi
  /// ngày, xanh băng) và làm nền khung video.
  static const Color ink = Color(0xFF2B302A);

  /// Màu riêng của các màn Kanji: đất nung.
  static const Color kanjiCoral = Color(0xFFC98773);
  static const Color kanjiCoralEnd = Color(0xFFB9735F);

  /// Độ hiếm của huy hiệu; nền đặc có chữ trắng ở cả hai chế độ.
  static const Color rarityLegendary = Color(0xFF9A6A2E);
  static const Color rarityLegendaryEnd = Color(0xFF7E5523);
  static const Color rarityEpic = Color(0xFF7A5C86);
  static const Color rarityEpicEnd = Color(0xFF654B70);
  static const Color rarityRare = Color(0xFF56705A);
  static const Color rarityRareEnd = Color(0xFF46604A);
  static const Color rarityCommon = Color(0xFF6E6E66);
  static const Color rarityCommonEnd = Color(0xFF5A5A53);

  /// Huy chương ba hạng đầu bảng xếp hạng.
  static const Color medalGold = Color(0xFFE2BC5C);
  static const Color medalGoldEnd = Color(0xFFC99A3A);
  static const Color medalSilver = Color(0xFFC4C1B8);
  static const Color medalSilverEnd = Color(0xFF9C988E);
  static const Color medalBronze = Color(0xFFC98B5A);
  static const Color medalBronzeEnd = Color(0xFF9A6339);

  /// Nền đặc của khối chuỗi ngày ở Lịch sử học và nút đăng nhập.
  static const Color historyHeroStart = Color(0xFF56705A);
  static const Color historyHeroEnd = Color(0xFF46604A);
  static const Color authButtonEnd = Color(0xFF46604A);

  /// Bốn mức của lịch hoạt động, ít tới nhiều. Chế độ sáng đậm dần so với ô trống
  /// sáng màu; chế độ tối sáng dần so với ô trống tối màu.
  static const List<Color> heatmapLight = [
    Color(0xFFC6D6C1),
    Color(0xFF9DB99A),
    Color(0xFF7B9A7C),
    Color(0xFF4F6853),
  ];
  static const List<Color> heatmapDark = [
    Color(0xFF34503A),
    Color(0xFF4A6E50),
    Color(0xFF6E9572),
    Color(0xFFA8C9A6),
  ];

  /// Icon kem trên khung màu nhận diện (ô của trang hub). Giữ nguyên ở cả hai
  /// chế độ vì khung màu không đổi; tên mục ngay dưới mới là phần mang nghĩa.
  static const Color onIdentity = Color(0xFFFFFCF6);

  /// Chữ hoặc icon đặt trên nền đặc [fill]: trắng khi đủ tương phản, không thì
  /// chữ tối. Màu lục, vàng, cam với chữ trắng chỉ đạt khoảng 2:1.
  static Color onFill(Color fill) {
    final light = fill.computeLuminance();
    return 1.05 / (light + 0.05) >= 4.5 ? Colors.white : ink;
  }

  /// Màu cấp độ JLPT, từ dễ (N5) đến khó (N1).
  static const Map<String, Color> jlptLevels = {
    'N5': Color(0xFF6F9A74),
    'N4': Color(0xFF8E9F5A),
    'N3': Color(0xFFC2A04E),
    'N2': Color(0xFFC98773),
    'N1': Color(0xFFB4574A),
  };
}

/// Thang khoảng cách 4pt. Chỉ dùng các bậc này, không chèn giá trị lẻ.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Padding chuẩn của một trang nội dung.
  static const EdgeInsets page = EdgeInsets.all(lg);
  static const EdgeInsets pageHorizontal = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets card = EdgeInsets.all(md);
}

/// Khoảng trống dựng sẵn, thay cho `SizedBox(height: 17)` rải rác.
abstract final class AppGap {
  static const Widget xs =
      SizedBox(height: AppSpacing.xs, width: AppSpacing.xs);
  static const Widget sm =
      SizedBox(height: AppSpacing.sm, width: AppSpacing.sm);
  static const Widget md =
      SizedBox(height: AppSpacing.md, width: AppSpacing.md);
  static const Widget lg =
      SizedBox(height: AppSpacing.lg, width: AppSpacing.lg);
  static const Widget xl =
      SizedBox(height: AppSpacing.xl, width: AppSpacing.xl);
}

/// Bo góc theo Japanese Cozy: tròn vừa phải, không tròn kiểu đồ chơi.
abstract final class AppRadius {
  static const double sm = 8;

  /// Ô nhập liệu, nhãn nhỏ.
  static const double md = 12;

  /// Nút bấm.
  static const double button = 14;

  /// Thẻ thường.
  static const double lg = 18;

  /// Thẻ lớn, hộp thoại, bảng trượt.
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius buttonAll = BorderRadius.all(Radius.circular(button));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

abstract final class AppElevation {
  static const double none = 0;
  static const double low = 2;
  static const double medium = 4;
  static const double high = 8;
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}

/// Bề rộng tối đa của vùng nội dung, theo loại nội dung.
///
/// Ba mức tách biệt vì biểu mẫu, nội dung đọc và dashboard có nhu cầu khác
/// nhau: kéo một biểu mẫu ra 1200px làm mắt phải quét ngang vô ích, còn ép
/// dashboard xuống 720px thì mất chỗ cho biểu đồ.
abstract final class AppContentWidth {
  /// Biểu mẫu, đăng nhập, hộp thoại nhập liệu.
  static const double form = 480;

  /// Nội dung đọc: chi tiết từ vựng, ngữ pháp, bài học, tin tức.
  static const double reading = 720;

  /// Bảng tin một cột (Trang chủ). Hẹp hơn [reading] để thẻ và lưới hai cột
  /// giữ đúng tỉ lệ như trên điện thoại thay vì bè ra trên màn hình rộng.
  static const double feed = 640;

  /// Trang chi tiết hai cột (chi tiết từ vựng): rộng hơn [reading] để đặt
  /// thẻ từ bên cạnh phần mở rộng, hẹp hơn [dashboard] để mắt không phải
  /// quét quá xa giữa hai cột.
  static const double detail = 960;

  /// Dashboard, bảng quản trị, lưới thẻ.
  static const double dashboard = 1200;
}

/// Mốc chuyển bố cục, tính theo bề rộng **cửa sổ**.
///
/// Các mốc dưới đây được suy ra từ diện tích còn lại sau khi trừ thanh điều
/// hướng và lề trang, không lấy theo một bảng có sẵn:
///
/// | Mốc | Phép tính | Kết quả |
/// | --- | --- | --- |
/// | [rail] 600 | 600 − 80 (rail thu gọn) − 2×16 (lề) | 488 ≥ [AppContentWidth.form] |
/// | [railExtended] 1024 | 1024 − 256 (rail mở rộng) − 2×24 (lề) | 720 = [AppContentWidth.reading] |
/// | [twoColumn] 1440 | 1440 − 256 − 2×24 | 1136 → hai cột 556 + khe 24 |
///
/// Đổi [railWidth] hay [railExtendedWidth] thì phải tính lại các mốc này.
abstract final class AppBreakpoints {
  /// Dưới mốc này dùng thanh điều hướng dưới; từ mốc này dùng rail thu gọn.
  static const double rail = 600;

  /// Từ mốc này rail hiện cả nhãn.
  static const double railExtended = 1024;

  /// Từ mốc này vùng nội dung đủ rộng để chia hai cột.
  static const double twoColumn = 1440;

  /// Bề rộng rail thu gọn (Material 3: 80).
  static const double railWidth = 80;

  /// Bề rộng rail mở rộng.
  static const double railExtendedWidth = 256;
}

/// Bảng màu Japanese Cozy của Trang chủ và khung điều hướng (chốt 2026-11-29):
/// nền giấy kem, thẻ trắng ngà, sage đậm cho hành động chính và liên kết, đất
/// nung cho chuỗi ngày, cát ấm cho XP.
///
/// Đây là giá trị thô cho chế độ sáng. Widget không đọc thẳng từ đây mà qua
/// `CalmColors.of(context)` để chế độ tối có bộ màu riêng.
abstract final class AppPalette {
  static const Color background = AppColors.background;
  static const Color card = AppColors.surface;
  static const Color cardBorder = AppColors.border;
  static const Color divider = Color(0xFFEFE6D7);
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;

  /// Sage đậm: nền thẻ "Tiếp tục học" (chữ trắng 5,4:1) và màu hành động chính.
  static const Color green = AppColors.primary;
  static const Color warm = AppColors.accent;

  /// Màu của thao tác, liên kết, mục đang chọn — sage đậm hơn [green] một bậc
  /// để chữ vẫn đạt 4,5:1 trên nền sương (Mist Green) của mục đang chọn.
  static const Color purple = Color(0xFF4F6853);
  static const Color purpleSoft = Color(0xFFE2EADC);

  /// Sage gốc và sương: vòng mục tiêu, ngày đã học, nền khối "Tiếp tục học".
  static const Color sage = AppColors.progress;
  static const Color mist = Color(0xFFDCE5D6);
  static const Color dustyRose = Color(0xFFE8D8D1);
  static const Color onDustyRose = Color(0xFF5E4F49);

  /// Đất nung đậm: chữ và vòng đánh dấu "hôm nay" (đất nung gốc làm chữ chỉ
  /// đạt 2,6:1).
  static const Color terracottaDeep = Color(0xFF96533F);

  static const Color streakCard = Color(0xFFF4E6E0);
  static const Color streakIconBg = Color(0xFFEBD3C9);
  static const Color streakIcon = Color(0xFFA65E48);
  static const Color streakValue = Color(0xFF6E3A2A);
  static const Color streakLabel = Color(0xFF7F4E3F);
  static const Color notificationDot = AppColors.streak;

  static const Color xpCard = Color(0xFFF6EEDF);
  static const Color xpIconBg = Color(0xFFEBDCC2);
  static const Color xpIcon = Color(0xFF8A6A3E);
  static const Color xpValue = Color(0xFF5E4626);
  static const Color xpLabel = Color(0xFF6E5636);

  static const Color kanjiTile = Color(0xFFF7F1E6);
  static const Color tagGreenBg = Color(0xFFE6EDE1);
  static const Color tagGreen = Color(0xFF46604A);

  static const Color navInactive = AppColors.textSecondary;

  /// Hình minh hoạ núi Phú Sĩ trên thẻ "Bài học tiếp theo" (vẽ bằng code, nền
  /// trong suốt): hai lớp núi sáng dần lên nền sage và chóp tuyết.
  static const Color illustrationHill = Color(0xFF6F8F72);
  static const Color illustrationMountain = Color(0xFF8FAA91);
  static const Color illustrationSnow = AppColors.surface;

  /// Màu mèo Yuzu (vẽ bằng code): thân trắng kem, đốm đất nung và nâu sẫm, khăn
  /// sage, má hồng phấn.
  static const Color yuzuFur = Color(0xFFFBF6EC);
  static const Color yuzuPatchOrange = Color(0xFFDB9A66);
  static const Color yuzuPatchDark = Color(0xFF3B3632);
  static const Color yuzuLine = Color(0xFF3F453D);
  static const Color yuzuCheek = Color(0xFFE8B4A0);
  static const Color yuzuNose = Color(0xFFC98773);
  static const Color yuzuScarf = Color(0xFF829B83);
  static const Color yuzuScarfShade = Color(0xFF6E8A70);
  static const Color yuzuInnerEar = Color(0xFFF0B7A6);
  static const Color yuzuMouth = Color(0xFFE07F7F);
  static const Color yuzuSparkle = Color(0xFFF2C46D);

  /// Màu chữ Hán đại diện từng ô ở "Góc học tập" (ô trắng ngà). Cùng độ dịu
  /// để tám ô đứng cạnh nhau không thành bảng màu sặc sỡ.
  static const Color lessonFg = Color(0xFF4F6853);
  static const Color vocabularyFg = terracottaDeep;
  static const Color kanjiFg = Color(0xFF7E5F38);
  static const Color exerciseFg = Color(0xFF4E6878);
  static const Color jlptFg = Color(0xFF7A6630);
  static const Color listeningFg = Color(0xFF3F6475);
  static const Color notebookFg = Color(0xFF8A4F5C);
  static const Color hanvietFg = Color(0xFF5B5A7E);
}
