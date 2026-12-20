import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/exercise.dart';

/// Một câu hỏi cùng các lựa chọn trả lời (bản thiết kế Japanese Cozy).
///
/// Đề nằm trên một tờ giấy; phương án ngắn (trợ từ, một chữ kana) xếp thành
/// lưới hai cột chữ lớn, phương án dài thành danh sách dọc. Chấm xong thì
/// phương án đúng được khoanh một vòng mực, phương án chọn sai bị gạch chéo —
/// như giáo viên chấm bài trên giấy.
///
/// Ở chế độ Luyện, [check] là kết quả server chấm câu này: chấm xong thì các
/// phương án khoá lại kèm lời giải. Ở chế độ Thi [check] là `null` và người học
/// đổi phương án tuỳ ý tới khi nộp.
class ExerciseQuestionCard extends StatelessWidget {
  const ExerciseQuestionCard({
    super.key,
    required this.question,
    required this.index,
    required this.userAnswers,
    required this.selectAnswer,
    this.readOnly = false,
    this.check,
  });

  final Question question;
  final int index;
  final Map<String, String> userAnswers;
  final bool readOnly;
  final void Function(String questionId, String answerId) selectAnswer;
  final ViewState<AnswerCheck>? check;

  /// Phương án dài tới chừng này ký tự thì vẫn vừa một ô lưới chữ lớn.
  static const int _shortAnswer = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = userAnswers[question.id];
    final checked = check?.valueOrNull;
    final locked = check is ViewLoading || checked != null;
    final grid = question.answers.length.isEven &&
        question.answers.every((answer) => answer.content.trim().characters.length <= _shortAnswer);


    return SingleChildScrollView(
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CozyPanel(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Chọn đáp án đúng',
                      style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                  const SizedBox(height: 10),
                  Text(question.content,
                      style: AppTypography.ui(
                          size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            QuizChoices(
              choices: [for (final answer in question.answers) answer.content],
              large: grid,
              numbered: true,
              stateOf: (index) => _stateOf(question.answers[index], selected: selected, checked: checked),
              onPick: locked || readOnly ? null : (index) => selectAnswer(question.id, question.answers[index].id),
            ),
            if (locked && checked != null) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LineIcon(CozyIcon.lock, size: 14, color: colors.textSecondary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Câu này đã chấm, không đổi được nữa',
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                  ),
                ],
              ),
            ],
            if (checked != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _feedback(checked),
            ] else if (check?.errorOrNull case final error?) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                '$error Chọn lại một phương án để chấm lại.',
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Đúng hay chưa, đáp án đúng là gì, và lời giải nếu đề có.
  Widget _feedback(AnswerCheck check) {
    final rightAnswer = question.answers.where((answer) => answer.id == check.correctAnswerId).firstOrNull;
    return QuizFeedback(
      correct: check.isCorrect,
      title: check.isCorrect
          ? 'Đúng rồi'
          : rightAnswer == null
              ? 'Chưa đúng'
              : 'Chưa đúng — đáp án là “${rightAnswer.content}”',
      detail: check.explanation,
    );
  }

  static QuizChoiceState _stateOf(Answer answer, {String? selected, AnswerCheck? checked}) {
    if (checked == null) return selected == answer.id ? QuizChoiceState.selected : QuizChoiceState.open;
    if (answer.id == checked.correctAnswerId) return QuizChoiceState.correct;
    if (answer.id == checked.answerId) return QuizChoiceState.wrong;
    return QuizChoiceState.faded;
  }
}


