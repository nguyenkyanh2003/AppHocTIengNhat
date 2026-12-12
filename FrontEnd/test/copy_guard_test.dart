import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bảng thuật ngữ của giao diện, viết thành luật có kiểm.
///
/// Một thứ chỉ mang một tên ở mọi màn: người học thấy "Chuỗi học" ở hub và
/// "Chuỗi ngày & XP" trên màn thì không chắc hai cái là một. Test đọc mọi chuỗi
/// chữ trong `lib/` (không đọc chú thích) và chặn tên cũ quay lại.
///
/// | Khái niệm | Dùng | Không dùng |
/// |---|---|---|
/// | số ngày học liên tiếp | Chuỗi ngày | Streak, Chuỗi học |
/// | bậc XP của tài khoản | Cấp | Level |
/// | bậc của một nhóm huy hiệu | Bậc | Cấp |
/// | N5–N1 | Trình độ | Cấp độ, Level |
/// | mốc tích luỹ "đạt 200 từ" | Cột mốc | Mục tiêu học tập |
/// | XP cần mỗi ngày | Mục tiêu ngày | — |
/// | màn thông tin tài khoản | Hồ sơ | Thông tin cá nhân |
/// | gửi lỗi và ý tưởng | Báo lỗi và góp ý | Báo cáo & góp ý |
/// | danh sách bài theo thứ tự | Lộ trình (chỉ một chỗ) | Lộ trình bài học |
/// | bản tải về máy | Bản đã tải | cache |
/// | thẻ tự tạo | Bộ thẻ | Flashcard (khi nói về bộ) |
///
/// Chính tả: dấu đặt kiểu mới (Xoá, Huỷ, Tuỳ, khoá) như phần lớn app; dấu `·`
/// ngăn các mẩu trên một dòng, dấu `•` chỉ đứng đầu dòng liệt kê.
const _forbidden = <String, String>{
  r'\b[Ss]treak\b': 'gọi là "Chuỗi ngày"',
  r'Chuỗi học': 'gọi là "Chuỗi ngày"',
  r'\bLevel\b': 'cấp XP là "Cấp", N5–N1 là "Trình độ"',
  r'[Cc]ấp độ': 'N5–N1 là "trình độ"',
  r'Mục tiêu học tập': 'mốc tích luỹ là "Cột mốc học tập"',
  r'Thông tin cá nhân': 'màn này là "Hồ sơ"',
  r'Báo cáo & góp ý': 'gọi là "Báo lỗi và góp ý"',
  r'Lộ trình bài học': '"Lộ trình" là tab; các bước trong một bài là "Các bước của bài"',
  r'\b[Cc]ache\b': 'người học không biết "cache"; gọi là "bản đã tải"',
  r'Mini Test': 'chữ Anh lạc giữa giao diện tiếng Việt',
  r'Pattern:': 'gọi là "Mẫu câu"',
  r'Thêm vào Flashcard': 'gọi là "Thêm vào bộ thẻ"',
  r'Xóa|xóa|Hủy|hủy|Tùy|tùy|[Kk]hóa': 'dấu đặt kiểu mới: Xoá, Huỷ, Tuỳ, khoá',
  r'\S • \S': 'giữa hai mẩu trên một dòng dùng "·"; "•" chỉ đứng đầu dòng liệt kê',
};

/// File được miễn, kèm lý do.
const _allowed = <String, String>{
  // Bảng dịch English/日本語 vẫn nằm trong file dù app chỉ còn tiếng Việt (G1).
  'lib/app/localization/app_localizations.dart': 'bảng dịch tiếng Anh, tiếng Nhật',
};

/// Từ có thể là khoá dữ liệu (`'streak'`, `'/streak'`): chỉ chặn khi nằm trong
/// một câu, tức chuỗi có khoảng trắng.
const _proseOnly = {r'\b[Ss]treak\b', r'\b[Cc]ache\b'};

/// Thư mục quản trị: người đọc là quản trị viên, tên trường trùng tên cột dữ
/// liệu ("Cấp độ" của file Excel nhập vào). Luật chính tả vẫn áp dụng.
const _adminOnlyTerms = {r'[Cc]ấp độ', r'\bLevel\b'};

const _singleQuoted = r"'(?:[^'\\\n]|\\.)*'";
const _doubleQuoted = r'"(?:[^"\\\n]|\\.)*"';
final _stringLiteral = RegExp('$_singleQuoted|$_doubleQuoted');
final _interpolation = RegExp(r'\$\{[^}]*\}|\$\w+');

/// Emoji vẽ theo phông của từng máy (mỗi nơi một kiểu, tô đặc màu) nên đứng cạnh
/// icon nét trông như lấy từ app khác: icon đi qua `LineIcon` hoặc `Icons.*`.
final _emoji = RegExp('[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{2B55}]', unicode: true);

/// Emoji chỉ còn được ở dữ liệu: giá trị dự phòng của trường `icon` mà server bắt
/// buộc (`icon ?? '🏆'`), app không vẽ trường này.
final _iconDataFallback = RegExp(r'\bicon\b.*\?\?');

/// Mọi chuỗi chữ trong `lib/` (bỏ chú thích, import và phần nội suy), kèm vị trí.
Iterable<({String path, int line, String text})> _literals() sync* {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    for (final (index, line) in file.readAsLinesSync().indexed) {
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//') || trimmed.startsWith('import ') || trimmed.startsWith('export ')) continue;
      // Log gỡ lỗi không hiện cho người học.
      if (trimmed.startsWith('debugPrint(')) continue;
      if (_iconDataFallback.hasMatch(line)) continue;
      for (final literal in _stringLiteral.allMatches(line)) {
        // Bỏ phần nội suy (`${streak.level}`, `$count`): đó là tên biến, không phải chữ hiện ra.
        yield (path: path, line: index + 1, text: literal.group(0)!.replaceAll(_interpolation, ''));
      }
    }
  }
}

void main() {
  test('giao diện dùng đúng một tên cho mỗi thứ, đúng chính tả đã chọn', () {
    final violations = <String>[];
    for (final (:path, :line, :text) in _literals()) {
      if (_allowed.containsKey(path)) continue;
      final admin = path.startsWith('lib/features/admin/');
      for (final MapEntry(key: pattern, value: reason) in _forbidden.entries) {
        if (admin && _adminOnlyTerms.contains(pattern)) continue;
        if (_proseOnly.contains(pattern) && !text.contains(' ')) continue;
        if (RegExp(pattern).hasMatch(text)) {
          violations.add('$path:$line: $text — $reason');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('giao diện không vẽ emoji: icon đi qua LineIcon hoặc Icons', () {
    final violations = [
      for (final (:path, :line, :text) in _literals())
        if (_emoji.hasMatch(text)) '$path:$line: $text',
    ];

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
