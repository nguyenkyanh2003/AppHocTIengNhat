import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// App tắt việc tải font lúc chạy (`useBundledFonts`), nên thiếu một file là chữ
/// ở độ đậm đó rơi về font dự phòng mà không test nào khác thấy.
void main() {
  const folder = 'assets/google_fonts';

  test('mọi độ đậm Nunito Sans app có thể xin đều nằm sẵn trong app', () {
    for (final variant in [
      'ExtraLight', 'Light', 'Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold', 'Black', //
    ]) {
      expect(File('$folder/NunitoSans-$variant.ttf').existsSync(), isTrue, reason: 'thiếu NunitoSans-$variant.ttf');
    }
  });

  test('Noto Sans JP có đúng hai độ đậm mà AppTypography quy về', () {
    for (final variant in ['Medium', 'Bold']) {
      final file = File('$folder/NotoSansJP-$variant.ttf');
      expect(file.existsSync(), isTrue, reason: 'thiếu NotoSansJP-$variant.ttf');
      // Bản cắt bằng tool/subset_noto_sans_jp.py; file gốc 5,7 MB lọt vào là quên cắt.
      expect(file.lengthSync(), lessThan(4 * 1024 * 1024), reason: 'NotoSansJP-$variant.ttf chưa được cắt');
    }
    final typography = File('lib/app/theme/app_typography.dart').readAsStringSync();
    expect(
      RegExp(r'notoSansJp\([^)]*fontWeight: (?!_japaneseWeight|FontWeight\.w[57]00)').hasMatch(typography),
      isFalse,
      reason: 'Noto Sans JP chỉ xin w500/w700 (hoặc qua _japaneseWeight), không thì xin một file app không có',
    );
  });

  test('thư mục font được khai báo và kèm giấy phép OFL', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- $folder/'));
    expect(File('$folder/OFL-NunitoSans.txt').existsSync(), isTrue);
    expect(File('$folder/OFL-NotoSansJP.txt').existsSync(), isTrue);
  });
}
