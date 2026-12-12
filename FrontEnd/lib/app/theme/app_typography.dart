import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


/// Thang chữ dùng chung cho cả chế độ sáng và tối.
///
/// Chỉ có một định nghĩa duy nhất: chế độ tối chỉ đổi màu chữ, không đổi cỡ hay
/// độ đậm.
///
/// Bảy bậc, nền 16px. Trước đây codebase dùng 20 cỡ khác nhau (9, 11, 13, 15,
/// 17, 22, 36, 42...) và cỡ phổ biến nhất là 12px — chữ cạnh nhau lệch 1-2px
/// đọc ra như lỗi chứ không ra nhịp, và 12px thì quá nhỏ cho một app học ngoại
/// ngữ. Muốn thêm bậc mới thì sửa ở đây, không đặt `fontSize` rời trong màn hình.
abstract final class AppTypography {
  static const double display = 32;
  static const double headline = 24;
  static const double title = 20;
  static const double subtitle = 18;
  static const double body = 16;
  static const double bodySmall = 14;
  static const double caption = 12;

  /// Mặt chữ tiếng Nhật trên thẻ chính của màn chi tiết từ vựng.
  static const double wordHero = 56;

  /// Nunito Sans cho chữ Latin (Japanese Cozy): dấu tiếng Việt đầy đủ, nét mềm
  /// nhưng không tròn kiểu đồ chơi.
  ///
  /// Nunito Sans không có chữ Nhật, mà tiêu đề, nút, thẻ từ... đều có lẫn kana
  /// và kanji. Thiếu font dự phòng, Flutter web phải tự tải chữ Nhật theo từng
  /// mảnh ký tự lần đầu gặp: chữ hiện ô trống rồi mới vẽ lại, trang giật đúng
  /// lúc người học đang cuộn. Dự phòng bằng chính Noto Sans JP thì chữ Nhật ở
  /// mọi chỗ dùng chung hai mặt chữ đã tải từ lúc dựng theme.
  static TextStyle _latin({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) {
    final style = GoogleFonts.nunitoSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
    return style.copyWith(fontFamilyFallback: [
      ...?style.fontFamilyFallback,
      _japanese(weight).fontFamily!,
    ]);
  }

  /// Noto Sans JP chỉ ở hai độ đậm: thường (w500) và đậm (w700).
  ///
  /// Mỗi độ đậm là một file font gần 3 MB đóng gói trong app
  /// (`assets/google_fonts/`); app chỉ mang hai file đó, nên mọi chỗ dùng chữ
  /// Nhật đều quy về hai mức này.
  static FontWeight _japaneseWeight(FontWeight weight) =>
      weight.value >= FontWeight.w600.value ? FontWeight.w700 : FontWeight.w500;

  static TextStyle _japanese(FontWeight weight) =>
      GoogleFonts.notoSansJp(fontWeight: _japaneseWeight(weight));

  /// Chữ giao diện của bảng màu Cozy (Trang chủ, thanh điều hướng). Cùng mặt
  /// chữ Nunito Sans với `textTheme` để cả app chỉ có một giọng chữ Latin.
  ///
  /// Không có chữ Nhật, nên cũng dự phòng bằng Noto Sans JP như [_latin].
  static TextStyle ui({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    final style = GoogleFonts.nunitoSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
    return style.copyWith(fontFamilyFallback: [
      ...?style.fontFamilyFallback,
      _japanese(weight).fontFamily!,
    ]);
  }

  /// Tiêu đề lớn/hero (màn chào, thẻ "Tiếp tục học", màn hoàn thành bài):
  /// Nunito Sans rất đậm, chữ hơi khít lại cho khối tiêu đề gọn.
  static TextStyle heroDisplay({
    double size = display,
    FontWeight weight = FontWeight.w800,
    Color? color,
    double? height,
  }) =>
      ui(size: size, weight: weight, color: color, height: height, letterSpacing: -0.3);

  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
  }) =>
      TextTheme(
        // Số liệu lớn, màn chào
        displayLarge: _latin(
            size: display,
            weight: FontWeight.w700,
            color: primary,
            height: 1.2,
            letterSpacing: -0.5),
        displayMedium: _latin(
            size: headline,
            weight: FontWeight.w700,
            color: primary,
            height: 1.25,
            letterSpacing: -0.3),
        displaySmall: _latin(
            size: title, weight: FontWeight.w700, color: primary, height: 1.3),

        // Tiêu đề màn và khối
        headlineLarge: _latin(
            size: headline,
            weight: FontWeight.w700,
            color: primary,
            height: 1.25),
        headlineMedium: _latin(
            size: title, weight: FontWeight.w600, color: primary, height: 1.3),
        headlineSmall: _latin(
            size: subtitle,
            weight: FontWeight.w600,
            color: primary,
            height: 1.35),

        // Tiêu đề thẻ
        titleLarge: _latin(
            size: title, weight: FontWeight.w600, color: primary, height: 1.3),
        titleMedium: _latin(
            size: subtitle,
            weight: FontWeight.w600,
            color: primary,
            height: 1.35),
        titleSmall: _latin(
            size: body, weight: FontWeight.w600, color: primary, height: 1.4),

        // Nội dung
        bodyLarge: _latin(
            size: body, weight: FontWeight.w400, color: primary, height: 1.5),
        bodyMedium: _latin(
            size: bodySmall,
            weight: FontWeight.w400,
            color: primary,
            height: 1.5),
        bodySmall: _latin(
            size: caption,
            weight: FontWeight.w400,
            color: secondary,
            height: 1.45),

        // Nhãn, nút, metadata
        labelLarge:
            _latin(size: bodySmall, weight: FontWeight.w600, color: primary),
        labelMedium:
            _latin(size: caption, weight: FontWeight.w500, color: secondary),
        labelSmall:
            _latin(size: caption, weight: FontWeight.w500, color: secondary),
      );

  /// Chữ Nhật là nội dung chính của app, không phải trang trí: kanji cần cỡ lớn
  /// và dòng thoáng thì mới đọc được nét. Noto Sans JP phủ đủ kanji/kana mà
  /// Nunito Sans không có, nét chuẩn sách giáo khoa nên dễ nhìn ra từng nét.
  ///
  /// `size` chỉ dành cho kanji đứng một mình làm tiêu điểm (thẻ ôn, màn chi
  /// tiết kanji, từ mới hôm nay) — chữ Hán cần to hơn hẳn chữ Latin cùng vai
  /// trò mới thấy nét.
  static TextStyle japaneseDisplay({
    Color? color,
    double size = 40,
    FontWeight weight = FontWeight.w500,
  }) =>
      GoogleFonts.notoSansJp(
        fontSize: size,
        fontWeight: _japaneseWeight(weight),
        height: 1.4,
        color: color,
      );

  /// Câu tiếng Nhật trong hội thoại, ví dụ, đề bài.
  static TextStyle japaneseBody({Color? color}) => GoogleFonts.notoSansJp(
        fontSize: subtitle,
        fontWeight: FontWeight.w500,
        height: 1.7,
        color: color,
      );

  /// Cách đọc (hiragana) đi kèm chữ Nhật — nhỏ và nhạt hơn câu chính.
  static TextStyle japaneseReading({required Color color}) => GoogleFonts.notoSansJp(
        fontSize: bodySmall,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: color,
      );
}
