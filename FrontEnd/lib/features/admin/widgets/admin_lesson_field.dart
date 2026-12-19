import 'package:flutter/material.dart';

import '../../../core/state/view_state.dart';
import '../../lessons/models/lesson.dart';

/// Ô chọn bài học trong các form quản trị, thay cho việc gõ tay ID.
///
/// Tự tải danh sách bài khi mở form. Tải hỏng thì vẫn giữ bài đang gán và cho
/// thử lại, các ô khác của form không bị ảnh hưởng.
class AdminLessonField extends StatefulWidget {
  const AdminLessonField({
    super.key,
    required this.loadLessons,
    required this.lessonId,
    required this.onChanged,
    this.lessonTitle,
    this.required = false,
  });

  final Future<ViewState<List<Lesson>>> Function() loadLessons;

  /// Bài đang gán; `null` là không thuộc bài nào.
  final String? lessonId;

  /// Tên của bài đang gán, để hiện trong lúc danh sách chưa tải xong.
  final String? lessonTitle;

  /// Bài vừa chọn; `null` khi gỡ khỏi bài học.
  final ValueChanged<Lesson?> onChanged;

  /// Bắt buộc chọn một bài: không có mục "Không thuộc bài nào".
  final bool required;

  @override
  State<AdminLessonField> createState() => _AdminLessonFieldState();
}

class _AdminLessonFieldState extends State<AdminLessonField> {
  ViewState<List<Lesson>> _lessons = const ViewState.loading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lessons = await widget.loadLessons();
    if (mounted) setState(() => _lessons = lessons);
  }

  void _retry() {
    setState(() => _lessons = const ViewState.loading());
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _lessons.valueOrNull ?? const <Lesson>[];
    final current = widget.lessonId;
    final failed = _lessons.errorOrNull != null;

    DropdownMenuItem<String?> item(String? id, String title) =>
        DropdownMenuItem(value: id, child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis));

    return DropdownButtonFormField<String?>(
      style: Theme.of(context).textTheme.bodyLarge,
      value: current,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Bài học',
        helperText: _lessons is ViewLoading ? 'Đang tải danh sách bài học…' : null,
        errorText: failed ? 'Không tải được danh sách bài học.' : null,
        suffixIcon: failed ? IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: _retry) : null,
      ),
      items: [
        if (!widget.required) item(null, 'Không thuộc bài nào'),
        // Bài đang gán luôn có mặt, kể cả khi danh sách chưa tải xong hay tải hỏng.
        if (current != null && !lessons.any((lesson) => lesson.id == current))
          item(current, widget.lessonTitle ?? 'Bài đang gán'),
        for (final lesson in lessons) item(lesson.id, '${lesson.level} · ${lesson.title}'),
      ],
      validator: widget.required ? (id) => id == null ? 'Vui lòng chọn bài học' : null : null,
      onChanged: lessons.isEmpty
          ? null
          : (id) => widget.onChanged(lessons.where((lesson) => lesson.id == id).firstOrNull),
    );
  }
}
