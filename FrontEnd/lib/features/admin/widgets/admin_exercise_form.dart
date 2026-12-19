import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../lessons/models/lesson.dart';
import '../models/admin_exercise.dart';
import 'admin_exercise_draft.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';
import 'admin_lesson_field.dart';
import 'admin_level_field.dart';
import 'admin_question_editor.dart';

/// Form soạn một bài tập: thông tin chung, danh sách câu hỏi và thanh lưu cố định
/// ở dưới. Rời trang khi còn thay đổi chưa lưu thì hỏi lại.
class AdminExerciseForm extends StatefulWidget {
  const AdminExerciseForm({
    super.key,
    required this.source,
    required this.loadLessons,
    required this.onSave,
    required this.onSaved,
    required this.onLeave,
  });

  /// Bài mở ra để sửa, hoặc [AdminExercise.blank].
  final AdminExercise source;
  final Future<ViewState<List<Lesson>>> Function() loadLessons;

  /// Trả `null` khi lưu xong, ngược lại là câu báo lỗi.
  final Future<String?> Function(ExerciseDraft draft) onSave;
  final VoidCallback onSaved;

  /// Rời trang mà không lưu, sau khi đã hỏi lại (nếu cần).
  final VoidCallback onLeave;

  @override
  State<AdminExerciseForm> createState() => _AdminExerciseFormState();
}

class _AdminExerciseFormState extends State<AdminExerciseForm> {
  final _formKey = GlobalKey<FormState>();
  late final _draft = AdminExerciseDraft(widget.source);
  bool _saving = false;

  /// Đã bấm lưu một lần: từ đây chỉ ra các câu còn thiếu.
  bool _attempted = false;
  String? _failure;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  String? _problem() {
    final fieldsValid = _formKey.currentState!.validate();
    if (_draft.questions.isEmpty) return 'Bài tập cần ít nhất một câu hỏi.';
    for (final (index, question) in _draft.questions.indexed) {
      if (question.problem case final problem?) return 'Câu ${index + 1}: $problem';
    }
    return fieldsValid ? null : 'Còn ô chưa hợp lệ ở phần thông tin chung.';
  }

  Future<void> _save() async {
    final problem = _problem();
    setState(() {
      _attempted = true;
      _failure = problem;
      _saving = problem == null;
    });
    if (problem != null) return;

    final failure = await widget.onSave(_draft.toDraft());
    if (!mounted) return;
    if (failure == null) return widget.onSaved();
    setState(() {
      _saving = false;
      _failure = failure;
    });
  }

  Future<void> _leave() async {
    if (_draft.isChanged) {
      final leave = await confirmAdminAction(
        context,
        title: 'Bỏ thay đổi?',
        message: 'Bài tập có thay đổi chưa lưu. Rời trang là mất những gì vừa sửa.',
        confirmLabel: 'Bỏ thay đổi',
        danger: true,
      );
      if (!leave) return;
    }
    if (mounted) widget.onLeave();
  }

  Future<void> _removeQuestion(int number, QuestionDraft question) async {
    final removed = question.content.text.trim().isEmpty ||
        await confirmAdminAction(
          context,
          title: 'Xoá câu $number?',
          message: question.content.text.trim(),
          confirmLabel: 'Xoá',
          danger: true,
        );
    if (removed && mounted) setState(() => _draft.removeQuestion(question));
  }

  @override
  Widget build(BuildContext context) {
    final questions = _draft.questions;
    return PopScope(
      // Gõ chữ không dựng lại form, nên có gì chưa lưu hay không chỉ xét lúc rời trang.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: ContentPane(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._details(),
                      AppGap.xl,
                      Text('Câu hỏi (${questions.length})', style: Theme.of(context).textTheme.titleMedium),
                      AppGap.md,
                      for (final (index, question) in questions.indexed)
                        AdminQuestionEditor(
                          key: ObjectKey(question),
                          number: index + 1,
                          question: question,
                          showProblem: _attempted,
                          onRemove: () => _removeQuestion(index + 1, question),
                        ),
                      OutlinedButton.icon(
                        onPressed: questions.length < AdminExerciseDraft.maxQuestions
                            ? () => setState(_draft.addQuestion)
                            : null,
                        icon: const Icon(Icons.add),
                        label: const Text('Thêm câu hỏi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _saveBar(context),
        ],
      ),
    );
  }

  List<Widget> _details() => [
        TextFormField(
          controller: _draft.title,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'Tên bài tập'),
          validator: adminRequired,
        ),
        AppGap.sm,
        AdminLessonField(
          loadLessons: widget.loadLessons,
          lessonId: _draft.lessonId,
          lessonTitle: _draft.lessonTitle.isEmpty ? null : _draft.lessonTitle,
          required: true,
          onChanged: (lesson) => setState(() => _draft.selectLesson(lesson)),
        ),
        AppGap.md,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                style: Theme.of(context).textTheme.bodyLarge,
                value: _draft.type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Loại'),
                items: [for (final type in exerciseTypes) DropdownMenuItem(value: type, child: Text(type))],
                onChanged: (type) => _draft.type = type ?? _draft.type,
              ),
            ),
            AppGap.md,
            Expanded(
              // Chọn bài học đổi cấp theo, mà ô chọn chỉ đọc giá trị lúc dựng lần đầu.
              child: AdminLevelField(
                key: ValueKey(_draft.level),
                value: _draft.level,
                onChanged: (level) => _draft.level = level,
              ),
            ),
          ],
        ),
        AppGap.md,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _draft.timeLimit,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Thời gian (phút)', helperText: '0 là không giới hạn'),
                validator: adminWholeNumber(0, 300),
              ),
            ),
            AppGap.md,
            Expanded(
              child: TextFormField(
                controller: _draft.passScore,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Điểm đạt (%)'),
                validator: adminWholeNumber(0, 100),
              ),
            ),
          ],
        ),
        AppGap.md,
        TextFormField(
          controller: _draft.description,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Mô tả (không bắt buộc)', alignLabelWithHint: true),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hiển thị với người học'),
          subtitle: const Text('Tắt để ẩn mà không xoá: kết quả đã nộp vẫn giữ.'),
          value: _draft.isActive,
          onChanged: (active) => setState(() => _draft.isActive = active),
        ),
      ];

  Widget _saveBar(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: ContentPane(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Text(_failure ?? '', style: TextStyle(color: context.colors.error)),
            ),
            AppGap.md,
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Lưu bài tập'),
            ),
          ],
        ),
      ),
    );
  }
}
