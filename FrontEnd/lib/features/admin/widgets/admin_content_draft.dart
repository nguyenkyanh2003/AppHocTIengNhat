import 'package:flutter/widgets.dart';

import '../../../core/network/api_envelope.dart';
import '../../lessons/models/lesson.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/admin_content_type.dart';
import '../utils/admin_content_format.dart';

/// Một ô chữ của form nội dung. [key] là tên trường trong document của server.
class AdminContentField {
  const AdminContentField(
    this.key,
    this.label, {
    this.required = false,
    this.number = false,
    this.list = false,
    this.lines = 1,
  });

  final String key;
  final String label;
  final bool required;

  /// Số nguyên từ 1.
  final bool number;

  /// Nhiều giá trị gõ chung một ô, cách nhau bằng dấu phẩy (âm On, âm Kun).
  final bool list;
  final int lines;
}

/// Các ô chữ của mỗi loại nội dung, theo thứ tự trong form. Ô đầu là mặt chữ.
List<AdminContentField> adminContentFields(AdminContentType type) => switch (type) {
      AdminContentType.vocabulary => const [
          AdminContentField('word', 'Từ vựng', required: true),
          AdminContentField('hiragana', 'Cách đọc', required: true),
          AdminContentField('meaning', 'Nghĩa', required: true),
          AdminContentField('usage_context', 'Ngữ cảnh sử dụng', lines: 2),
        ],
      AdminContentType.kanji => const [
          AdminContentField('character', 'Ký tự Kanji', required: true),
          AdminContentField('meaning', 'Nghĩa', required: true),
          AdminContentField('hanviet', 'Âm Hán Việt'),
          AdminContentField('onyomi', 'Âm On, cách nhau bằng dấu phẩy', list: true),
          AdminContentField('kunyomi', 'Âm Kun, cách nhau bằng dấu phẩy', list: true),
        ],
      AdminContentType.grammar => const [
          AdminContentField('title', 'Tên ngữ pháp', required: true),
          AdminContentField('structure', 'Cấu trúc', required: true),
          AdminContentField('meaning', 'Ý nghĩa', required: true),
          AdminContentField('usage', 'Cách dùng', lines: 3),
        ],
      AdminContentType.lessons => const [
          AdminContentField('title', 'Tiêu đề bài học', required: true),
          AdminContentField('order', 'Thứ tự', required: true, number: true),
          AdminContentField('type', 'Loại bài học'),
          AdminContentField('description', 'Mô tả', lines: 3),
          AdminContentField('content_html', 'Nội dung HTML', lines: 5),
        ],
    };

/// Các ô của một ví dụ và số ví dụ tối đa server nhận; `null` với bài học.
({List<AdminContentField> fields, int max})? adminExampleShape(AdminContentType type) => switch (type) {
      AdminContentType.vocabulary => (
          fields: const [
            AdminContentField('sentence', 'Câu ví dụ', required: true),
            AdminContentField('meaning', 'Nghĩa câu ví dụ'),
          ],
          max: 10,
        ),
      AdminContentType.grammar => (
          fields: const [
            AdminContentField('sentence', 'Câu ví dụ', required: true),
            AdminContentField('meaning', 'Nghĩa câu ví dụ', required: true),
          ],
          max: 10,
        ),
      AdminContentType.kanji => (
          fields: const [
            AdminContentField('word', 'Từ ví dụ', required: true),
            AdminContentField('hiragana', 'Cách đọc từ ví dụ', required: true),
            AdminContentField('meaning', 'Nghĩa từ ví dụ', required: true),
          ],
          max: 20,
        ),
      AdminContentType.lessons => null,
    };

/// Một ví dụ đang sửa.
class AdminExampleDraft {
  AdminExampleDraft(this.fields, [this._source = const {}])
      : controllers = {
          for (final field in fields) field.key: TextEditingController(text: '${_source[field.key] ?? ''}'),
        };

  final List<AdminContentField> fields;
  final Map<String, TextEditingController> controllers;
  final Map _source;

  String _value(String key) => controllers[key]!.text.trim();

  /// Để trống cả dòng: coi như không có ví dụ này, không bắt nhập.
  bool get isBlank => controllers.keys.every((key) => _value(key).isEmpty);

  JsonObject toJson() {
    final text = fields.first.key;
    return {
      for (final key in controllers.keys) key: _value(key),
      // Tệp đọc gắn với đúng câu cũ, đổi câu thì bỏ.
      if (_source['audio_url'] case final Object audio when _source[text] == _value(text)) 'audio_url': audio,
    };
  }

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}

/// Nội dung đang soạn trong form thêm, sửa hoặc nhân bản một mục.
class AdminContentDraft {
  AdminContentDraft(this.type, {JsonObject? item, bool duplicate = false})
      : isNew = item == null || duplicate,
        level = kJlptLevels.contains(item?['level']) ? item!['level'] as String : kJlptLevels.first {
    for (final field in adminContentFields(type)) {
      final value = item?[field.key];
      controllers[field.key] = TextEditingController(text: value is List ? value.join(', ') : '${value ?? ''}');
    }
    if (duplicate) _renameCopy();

    final lesson = item?['lesson'] ?? item?['lesson_id'] ?? item?['lessonId'];
    lessonId = adminContentReferenceId(lesson);
    lessonTitle = lesson is Map ? lesson['title'] as String? : null;

    if (adminExampleShape(type)?.fields case final fields?) {
      if (item?['examples'] case final List saved) {
        examples.addAll(saved.whereType<Map>().map((example) => AdminExampleDraft(fields, example)));
      }
    }
  }

  final AdminContentType type;

  /// Đang tạo mục mới (kể cả nhân bản), không phải sửa mục có sẵn.
  final bool isNew;
  final controllers = <String, TextEditingController>{};
  final examples = <AdminExampleDraft>[];
  final _removed = <AdminExampleDraft>[];
  String level;
  String? lessonId;
  String? lessonTitle;

  /// Mặt chữ Kanji là duy nhất nên bản sao để trống; tên bài học và ngữ pháp
  /// thêm hậu tố.
  void _renameCopy() {
    final title = controllers.values.first;
    if (type == AdminContentType.kanji) title.clear();
    if (type == AdminContentType.grammar || type == AdminContentType.lessons) title.text += ' (bản sao)';
  }

  void selectLesson(Lesson? lesson) {
    lessonId = lesson?.id;
    lessonTitle = lesson?.title;
  }

  void addExample() => examples.add(AdminExampleDraft(adminExampleShape(type)!.fields));

  /// Ô nhập của dòng bị bỏ chỉ huỷ cùng form: widget của nó còn sống tới lần dựng sau.
  void removeExample(AdminExampleDraft example) {
    examples.remove(example);
    _removed.add(example);
  }

  /// Document gửi lên server. Sửa thì gửi cả ô trống để xoá được giá trị cũ; tạo
  /// mới thì bỏ ô trống cho server dùng giá trị mặc định.
  JsonObject toJson() {
    final document = <String, dynamic>{'level': level};
    for (final field in adminContentFields(type)) {
      final text = controllers[field.key]!.text.trim();
      if (isNew && text.isEmpty) continue;
      document[field.key] = field.number
          ? int.parse(text)
          : field.list
              ? splitAdminList(text)
              : text;
    }
    if (_lessonKey case final key?) {
      if (!isNew || lessonId != null) document[key] = lessonId;
    }
    if (adminExampleShape(type) != null) {
      document['examples'] = [
        for (final example in examples)
          if (!example.isBlank) example.toJson(),
      ];
    }
    return document;
  }

  /// Tên trường bài học trong body của từng API; bài học thì không thuộc bài nào.
  String? get _lessonKey => switch (type) {
        AdminContentType.vocabulary => 'lesson',
        AdminContentType.kanji => 'lessonId',
        AdminContentType.grammar => 'lessonID',
        AdminContentType.lessons => null,
      };

  bool get hasLesson => _lessonKey != null;

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    for (final example in [...examples, ..._removed]) {
      example.dispose();
    }
  }
}
