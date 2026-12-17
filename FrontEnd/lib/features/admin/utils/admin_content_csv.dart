import 'dart:convert';
import 'dart:typed_data';

import '../models/admin_content_type.dart';
import 'admin_content_format.dart';

/// Đọc và ghi nội dung quản trị dạng CSV (UTF-8 có BOM để Excel mở đúng dấu).
abstract final class AdminContentCsv {
  static List<Map<String, dynamic>> decode(
    AdminContentType type,
    List<int> bytes,
  ) {
    final csv =
        utf8.decode(bytes, allowMalformed: false).replaceFirst('\ufeff', '');
    final table = _parse(csv);
    if (table.length < 2) {
      throw const FormatException('Tệp CSV không có dòng dữ liệu.');
    }
    final headers = table.first.map((value) => value.trim()).toList();
    final rows = table
        .skip(1)
        .where((row) => row.any((cell) => cell.trim().isNotEmpty))
        .map((row) {
      final raw = <String, dynamic>{};
      for (var index = 0; index < headers.length; index++) {
        raw[headers[index]] = index < row.length ? row[index].trim() : '';
      }
      return _normalize(type, raw);
    }).toList();
    if (rows.isEmpty) {
      throw const FormatException('Tệp CSV không có dữ liệu.');
    }
    return rows;
  }

  static Uint8List encode(
    AdminContentType type,
    List<Map<String, dynamic>> rows,
  ) {
    final selectedColumns = _exportColumns(type);
    final buffer = StringBuffer()
      ..writeln(selectedColumns.map(_cell).join(','));
    for (final row in rows) {
      buffer.writeln(
        selectedColumns
            .map((column) => _cell(displayValue(row[column])))
            .join(','),
      );
    }
    return Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(buffer.toString()),
    ]);
  }

  /// Các cột đọc được khi nhập, theo tên trường của document.
  static List<String> importColumns(AdminContentType type) => switch (type) {
        AdminContentType.vocabulary => ['lesson', 'word', 'hiragana', 'meaning', 'level', 'usage_context'],
        AdminContentType.kanji => ['lessonId', 'character', 'hanviet', 'onyomi', 'kunyomi', 'meaning', 'level'],
        AdminContentType.grammar => ['title', 'structure', 'meaning', 'usage', 'level', 'lesson_id', 'difficulty'],
        AdminContentType.lessons => ['title', 'level', 'order', 'description', 'type', 'content_html'],
      };

  /// Cột của tệp xuất. Không có `content_html`: API danh sách bài học không trả
  /// trường này, xuất ra sẽ là một cột luôn trống.
  static List<String> _exportColumns(AdminContentType type) =>
      ['_id', ...importColumns(type).where((column) => column != 'content_html')];

  static String displayValue(dynamic value) {
    if (value is List) return value.join('|');
    if (value is Map) {
      return (value['_id'] ?? value['id'])?.toString() ?? jsonEncode(value);
    }
    return value?.toString() ?? '';
  }

  static List<List<String>> _parse(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;

    for (var index = 0; index < input.length; index++) {
      final char = input[index];
      if (char == '"') {
        if (quoted && index + 1 < input.length && input[index + 1] == '"') {
          cell.write('"');
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (char == ',' && !quoted) {
        row.add(cell.toString());
        cell.clear();
      } else if ((char == '\n' || char == '\r') && !quoted) {
        if (char == '\r' &&
            index + 1 < input.length &&
            input[index + 1] == '\n') {
          index++;
        }
        row.add(cell.toString());
        cell.clear();
        rows.add(row);
        row = <String>[];
      } else {
        cell.write(char);
      }
    }
    if (quoted) {
      throw const FormatException('Dấu ngoặc kép trong CSV chưa đóng.');
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }

  static Map<String, dynamic> _normalize(AdminContentType type, Map<String, dynamic> row) {
    String value(String key, [String? alias]) => '${row[key] ?? row[alias] ?? ''}'.trim();

    // Ô trống của cột không bắt buộc thì bỏ hẳn, để server dùng giá trị mặc định.
    Map<String, dynamic> optional(Map<String, String> fields) => {
          for (final MapEntry(:key, :value) in fields.entries)
            if (value.isNotEmpty) key: value,
        };

    return switch (type) {
      AdminContentType.vocabulary => {
          'word': value('word'),
          'hiragana': value('hiragana', 'reading'),
          'meaning': value('meaning'),
          'level': value('level'),
          ...optional({'lesson': value('lesson', 'lessonId'), 'usage_context': value('usage_context')}),
        },
      AdminContentType.kanji => {
          'character': value('character'),
          'meaning': value('meaning'),
          'level': value('level'),
          'onyomi': splitAdminList(value('onyomi')),
          'kunyomi': splitAdminList(value('kunyomi')),
          ...optional({'lessonId': value('lessonId', 'lesson'), 'hanviet': value('hanviet')}),
        },
      AdminContentType.grammar => {
          'title': value('title'),
          'structure': value('structure', 'pattern'),
          'meaning': value('meaning'),
          'level': value('level'),
          if (int.tryParse(value('difficulty')) case final difficulty?) 'difficulty': difficulty,
          ...optional({'usage': value('usage'), 'lessonID': value('lesson_id', 'lessonID')}),
        },
      AdminContentType.lessons => {
          'title': value('title'),
          'level': value('level'),
          'order': int.tryParse(value('order')) ?? 1,
          ...optional({
            'description': value('description'),
            'type': value('type'),
            'content_html': value('content_html'),
          }),
        },
    };
  }

  static String _cell(Object? value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }
}
