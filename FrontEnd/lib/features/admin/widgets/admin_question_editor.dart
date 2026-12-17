import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import 'admin_exercise_draft.dart';

/// Một câu hỏi trong form soạn bài tập: thu gọn chỉ hiện đề, mở ra để sửa đề, các
/// đáp án, đáp án đúng và lời giải.
class AdminQuestionEditor extends StatefulWidget {
  const AdminQuestionEditor({
    super.key,
    required this.number,
    required this.question,
    required this.showProblem,
    required this.onRemove,
  });

  /// Số thứ tự của câu, từ 1.
  final int number;
  final QuestionDraft question;

  /// Đã bấm lưu một lần: chỉ ra câu còn thiếu gì, và báo tiếp trong lúc sửa.
  final bool showProblem;
  final VoidCallback onRemove;

  @override
  State<AdminQuestionEditor> createState() => _AdminQuestionEditorState();
}

class _AdminQuestionEditorState extends State<AdminQuestionEditor> {
  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final text = question.content.text.trim();
    final problem = widget.showProblem ? question.problem : null;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // Câu mới mở sẵn để nhập; câu có sẵn thu gọn cho dễ lướt cả bài.
        initiallyExpanded: text.isEmpty,
        title: Text(
          'Câu ${widget.number}${text.isEmpty ? '' : ' · $text'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: problem == null ? null : Text(problem, style: TextStyle(color: context.colors.error)),
        childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
        children: [
          _field(question.content, 'Câu hỏi', lines: 3),
          AppGap.md,
          for (final (index, answer) in question.answers.indexed) _answer(index, answer),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (question.answers.length < QuestionDraft.maxAnswers)
                  TextButton.icon(
                    onPressed: () => setState(question.addAnswer),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm đáp án'),
                  ),
                TextButton.icon(
                  onPressed: widget.onRemove,
                  style: TextButton.styleFrom(foregroundColor: context.colors.error),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Xoá câu này'),
                ),
              ],
            ),
          ),
          AppGap.sm,
          _field(question.explanation, 'Lời giải (không bắt buộc)', lines: 3),
        ],
      ),
    );
  }

  Widget _answer(int index, AnswerDraft answer) {
    final question = widget.question;
    return Padding(
      key: ObjectKey(answer),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Semantics(
            label: 'Đáp án ${index + 1} là đáp án đúng',
            child: Radio<AnswerDraft>(
              value: answer,
              groupValue: question.correct,
              onChanged: (value) => setState(() => question.correct = value),
            ),
          ),
          Expanded(child: _field(answer.content, 'Đáp án ${index + 1}')),
          if (question.answers.length > QuestionDraft.minAnswers)
            IconButton(
              tooltip: 'Bỏ đáp án ${index + 1}',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => question.removeAnswer(answer)),
            ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, {int lines = 1}) => TextField(
        controller: controller,
        minLines: 1,
        maxLines: lines,
        decoration: InputDecoration(labelText: label),
        // Tiêu đề thu gọn và lời báo thiếu đọc từ chính các ô này.
        onChanged: (_) => _rebuild(),
      );
}
