import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Service worker mặc định của Flutter trả bản đã lưu trước, nên sau mỗi lần cập
/// nhật người dùng web vẫn thấy bản cũ cho tới lần tải lại thứ hai. Mixi thay nó
/// bằng `web/sw.js`; bật lại cái mặc định là lỗi đó quay lại mà không test nào khác thấy.
void main() {
  String code(String path) => File(path)
      .readAsLinesSync()
      .where((line) => !line.trimLeft().startsWith('//'))
      .join('\n');

  test('bản web không dùng service worker mặc định của Flutter', () {
    final bootstrap = code('web/flutter_bootstrap.js');
    expect(bootstrap, contains('_flutter.loader.load()'));
    expect(bootstrap, isNot(contains('serviceWorkerSettings')));
  });

  test('trang chủ dọn bộ nhớ của service worker cũ trước khi nạp ứng dụng', () {
    final html = code('web/index.html');
    final clear = html.indexOf("startsWith('flutter-')");
    final load = html.indexOf("script.src = 'flutter_bootstrap.js'");
    expect(clear, greaterThan(0));
    expect(load, greaterThan(clear));
    expect(html, contains("register('sw.js')"));
  });
}
