import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/privacy_policy_html.dart';

void main() {
  test('trang chính sách riêng tư công khai khớp chữ với bản trong app', () {
    // Git trên Windows có thể đổi xuống dòng thành CRLF lúc checkout.
    expect(
      File('web/privacy.html').readAsStringSync().replaceAll('\r\n', '\n'),
      renderPrivacyPolicyHtml(),
      reason: 'sửa nội dung trong app thì chạy lại: dart run tool/privacy_policy_html.dart',
    );
  });
}
