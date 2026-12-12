import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Chữ có cỡ riêng đi qua `AppTypography.ui(...)`, không dựng `TextStyle(fontSize:)`.
///
/// `TextStyle` rời không mang phông: chữ lấy họ phông của độ đậm thừa hưởng rồi
/// Flutter tự "tô đậm giả" khi đổi `fontWeight`, nên cùng chữ w800 mà màn này
/// nét dày, màn kia nét mảnh. `AppTypography.ui` nạp đúng mặt chữ của độ đậm đó
/// và có sẵn dự phòng chữ Nhật. `TextStyle` chỉ đổi màu hoặc độ đậm (kế thừa
/// cỡ từ ngữ cảnh) thì vẫn được.
void main() {
  test('không còn TextStyle tự đặt cỡ chữ trong lib/', () {
    final violations = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in RegExp(r'TextStyle\(').allMatches(source)) {
        // Lấy phần đối số tới dấu ngoặc đóng tương ứng.
        var depth = 1;
        var end = match.end;
        while (depth > 0 && end < source.length) {
          final char = source[end];
          if (char == '(') depth++;
          if (char == ')') depth--;
          end++;
        }
        final arguments = source.substring(match.end, end - 1);
        if (RegExp(r'\bfontSize\s*:').hasMatch(arguments)) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length + 1;
          violations.add('${file.path}:$line');
        }
      }
    }
    expect(violations, isEmpty, reason: 'dùng AppTypography.ui(size: ...):\n${violations.join('\n')}');
  });
}
