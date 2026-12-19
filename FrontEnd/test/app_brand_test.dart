import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/app_brand.dart';

/// Tên app nằm ở cả những tệp nền tảng không đọc được hằng Dart. Đổi tên mà sót
/// một chỗ thì người dùng thấy hai tên khác nhau cho cùng một app.
void main() {
  String read(String path) => File(path).readAsStringSync();

  test('tên app ở web, Android, iOS, Windows và Linux khớp với trong code', () {
    final html = read('web/index.html');
    expect(html, contains('<title>$appName · $appTagline</title>'));
    expect(html, contains('name="apple-mobile-web-app-title" content="$appName"'));

    final manifest = jsonDecode(read('web/manifest.json')) as Map<String, dynamic>;
    expect((manifest['short_name'], manifest['name']), (appName, '$appName · $appTagline'));

    expect(read('android/app/src/main/AndroidManifest.xml'), contains('android:label="$appName"'));
    expect(
      RegExp(r'<key>CFBundle(?:DisplayName|Name)</key>\s*<string>([^<]*)</string>')
          .allMatches(read('ios/Runner/Info.plist'))
          .map((match) => match[1]),
      [appName, appName],
    );
    expect(read('windows/runner/main.cpp'), contains('window.Create(L"$appName"'));
    expect(read('linux/runner/my_application.cc'), contains('gtk_window_set_title(window, "$appName")'));
  });

  test('không còn tên cũ trong giao diện', () {
    final leftovers = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && file.readAsStringSync().contains(RegExp('App Học Tiếng Nhật|Học Tiếng Nhật')))
          file.path,
    ];
    expect(leftovers, isEmpty);
  });
}
