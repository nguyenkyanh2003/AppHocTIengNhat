// Dựng `web/privacy.html` từ đúng nội dung chính sách riêng tư trong app.
//
// Cửa hàng ứng dụng cần một địa chỉ công khai cho chính sách riêng tư; trang này
// được phục vụ cùng bản web tại `<địa chỉ app>/privacy.html`. Sửa nội dung ở
// `lib/features/settings/models/privacy_policy.dart` rồi chạy:
//
//   dart run tool/privacy_policy_html.dart
//
// `test/privacy_policy_test.dart` báo đỏ nếu tệp HTML lệch với nội dung trong app.
import 'dart:io';

import 'package:apphoctiengnnhat/app/app_brand.dart';
import 'package:apphoctiengnnhat/features/settings/models/privacy_policy.dart';

String _escape(String text) =>
    text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String renderPrivacyPolicyHtml() {
  final buffer = StringBuffer()
    ..writeln('<!DOCTYPE html>')
    ..writeln('<html lang="vi">')
    ..writeln('<head>')
    ..writeln('  <meta charset="UTF-8">')
    ..writeln('  <meta name="viewport" content="width=device-width, initial-scale=1">')
    ..writeln('  <title>Chính sách riêng tư · $appName</title>')
    ..writeln('  <style>')
    ..writeln('    :root { color-scheme: light dark; }')
    ..writeln('    body { margin: 0; background: #F3EBDD; color: #2F302B; '
        'font: 16px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }')
    ..writeln('    main { max-width: 720px; margin: 0 auto; padding: 32px 20px 48px; }')
    ..writeln('    h1 { font-size: 28px; line-height: 1.25; margin: 0 0 4px; }')
    ..writeln('    h2 { font-size: 19px; line-height: 1.3; margin: 32px 0 8px; }')
    ..writeln('    p { margin: 0 0 10px; }')
    ..writeln('    .updated { color: #66665E; font-size: 14px; margin-bottom: 16px; }')
    ..writeln('    @media (prefers-color-scheme: dark) {')
    ..writeln('      body { background: #1E211D; color: #E9E4D8; }')
    ..writeln('      .updated { color: #A9A596; }')
    ..writeln('    }')
    ..writeln('  </style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>')
    ..writeln('  <h1>Chính sách riêng tư</h1>')
    ..writeln('  <p class="updated">Cập nhật ngày ${_escape(PrivacyPolicy.updated)}</p>')
    ..writeln('  <p>${_escape(PrivacyPolicy.intro)}</p>');
  for (final section in PrivacyPolicy.sections) {
    buffer.writeln('  <h2>${_escape(section.title)}</h2>');
    for (final paragraph in section.paragraphs) {
      buffer.writeln('  <p>${_escape(paragraph)}</p>');
    }
  }
  buffer
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return buffer.toString();
}

void main() {
  File('web/privacy.html').writeAsStringSync(renderPrivacyPolicyHtml());
  stdout.writeln('Đã ghi web/privacy.html');
}
