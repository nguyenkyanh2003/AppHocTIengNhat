import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Font nằm sẵn trong `assets/google_fonts/`, không tải từ Google lúc chạy.
///
/// Tải lúc chạy thì lần đầu mở app khi mất mạng chữ rơi về font dự phòng, còn
/// trên web nhãn chip bị cắt mép trong vài giây đầu (chữ đo bằng font dự phòng
/// rồi vẽ lại bằng font thật). Đóng gói thì font có ngay từ khung hình đầu, và
/// app không gửi địa chỉ IP của người học tới máy chủ Google Fonts.
///
/// Gọi một lần trước `runApp`.
void useBundledFonts() {
  GoogleFonts.config.allowRuntimeFetching = false;
  // Giấy phép SIL OFL buộc phát hành kèm văn bản giấy phép; hiện ở màn
  // "Giấy phép mã nguồn mở" trong Giới thiệu.
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Nunito Sans', 'OFL-NunitoSans.txt'),
      ('Noto Sans JP', 'OFL-NotoSansJP.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/google_fonts/$file');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
