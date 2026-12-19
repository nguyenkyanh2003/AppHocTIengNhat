import 'package:flutter/material.dart';

import '../../../shared/widgets/cozy_quiz.dart';
import '../models/exercise.dart';

/// Đầu màn làm bài: nút rời bài, tên bài và chế độ, vị trí câu đang mở, số câu
/// đã trả lời, và một hàng ô — mỗi câu một ô.
///
/// Ở chế độ Luyện ô của câu đã chấm có dấu đúng/sai, nên người học thấy cả
/// đường đi của mình chứ không chỉ một con số. Ở chế độ Thi ô chỉ cho biết câu
/// nào đã trả lời — chưa chấm thì chưa lộ đúng sai.
///
/// Nút rời bài nằm ở đây, cùng chỗ với đầu màn học bài (`StudyProgressHeader`):
/// màn làm bài không dựng `AppBar`.
class ExerciseProgressBar extends StatelessWidget {
  const ExerciseProgressBar({
    super.key,
    required this.exercise,
    required this.userAnswers,
    required this.currentIndex,
    required this.onClose,
    required this.onJump,
    this.correct,
    this.verdicts,
  });

  final Exercise exercise;
  final Map<String, String> userAnswers;

  /// Chỉ số câu đang mở, tính từ 0.
  final int currentIndex;

  final VoidCallback onClose;

  /// Chạm ô của một câu để mở thẳng câu đó.
  final ValueChanged<int> onJump;

  /// Số câu đúng đã chấm ở chế độ Luyện; `null` ở chế độ Thi (chưa chấm gì).
  final int? correct;

  /// Kết quả chấm từng câu theo thứ tự đề (Luyện); `null` ở ô chưa chấm.
  final List<bool?>? verdicts;

  @override
  Widget build(BuildContext context) {
    final questions = exercise.questions;
    final practice = correct != null;
    return QuizHeader(
      title: exercise.title,
      pill: practice ? 'Luyện' : 'Thi',
      index: currentIndex,
      total: questions.length,
      onClose: onClose,
      onJump: onJump,
      closeTooltip: 'Rời bài tập',
      status: practice ? 'Đúng $correct / ${userAnswers.length}' : 'Đã trả lời ${userAnswers.length} / ${questions.length}',
      verdicts: verdicts,
      answered: [for (final question in questions) userAnswers.containsKey(question.id)],
    );
  }
}
