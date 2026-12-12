import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/app_version.dart';

void main() {
  test('phiên bản hiện trong app khớp với version của pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((line) => line.startsWith('version:'));
    final declared = line.substring('version:'.length).trim();

    expect(declared, '$appVersion+$appBuildNumber', reason: 'nâng phiên bản thì sửa cả lib/app/app_version.dart');
  });
}
