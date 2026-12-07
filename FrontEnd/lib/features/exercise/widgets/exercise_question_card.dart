import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/exercise.dart';

/// Một câu hỏi cùng các lựa chọn trả lời.
///
/// Câu hỏi là **chữ trên nền trang**, không phải một thẻ: nó là nội dung của
/// màn, còn thẻ có viền thì dành cho thứ bấm được. Trước đây câu hỏi nằm trong
/// một hộp có bóng đổ kèm nhãn chữ "Câu hỏi" và một badge số thứ tự — thanh
/// tiến độ đã nói "Câu 3/10" rồi, nên cả ba thứ đó chỉ là lớp vỏ.
///
/// Ở chế độ Luyện, [check] là kết quả server chấm câu này: chấm xong thì các
/// phương án khoá lại, phương án đúng và phương án chọn sai hiện ra, kèm lời
/// giải — cùng cách phản hồi với Cầu Hán Việt. Ở chế độ Thi [check] là `null`
/// và người học đổi phương án tuỳ ý tới khi nộp.
class ExerciseQuestionCard extends StatelessWidget {
  const ExerciseQuestionCard({
    super.key,
    required this.question,
    required this.index,
    required this.userAnswers,
    required this.selectAnswer,
    this.check,
  });

  final Question question;
  final int index;
  final Map<String, String> userAnswers;
  final void Function(String questionId, String answerId) selectAnswer;
  final ViewState<AnswerCheck>? check;

  @override
  Widget build(BuildContext context) {
    final selected = userAnswers[question.id];
    final checked = check?.valueOrNull;
    final locked = check is ViewLoading || checked != null;

    return SingleChildScrollView(
      child: ContentPane(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question.content, style: Theme.of(context).textTheme.headlineSmall),
            AppGap.xl,
            for (final (position, answer) in question.answers.indexed) ...[
              if (position > 0) AppGap.md,
              _Option(
                answer: answer,
                letter: String.fromCharCode(65 + position),
                state: _stateOf(answer, selected: selected, checked: checked),
                position: position + 1,
                total: question.answers.length,
                onSelect: locked ? null : () => selectAnswer(question.id, answer.id),
              ),
            ],
            if (checked != null) ...[
              AppGap.lg,
              _Feedback(check: checked, question: question),
            ] else if (check?.errorOrNull case final error?) ...[
              AppGap.lg,
              Text(
                '$error Chọn lại một phương án để chấm lại.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static _OptionState _stateOf(Answer answer, {String? selected, AnswerCheck? checked}) {
    if (checked == null) return selected == answer.id ? _OptionState.selected : _OptionState.open;
    if (answer.id == checked.correctAnswerId) return _OptionState.correct;
    if (answer.id == checked.answerId) return _OptionState.wrong;
    return _OptionState.faded;
  }
}

enum _OptionState { open, selected, correct, wrong, faded }

/// Một phương án trả lời.
///
/// `InkWell` chứ không `GestureDetector`: phương án là thứ người học chạm
/// nhiều nhất trong cả app, nên nó phải có vệt chạm, trạng thái trỏ chuột, nhận
/// được tiêu điểm bàn phím, và được đọc ra là một lựa chọn trong nhóm.
class _Option extends StatelessWidget {
  const _Option({
    required this.answer,
    required this.letter,
    required this.state,
    required this.position,
    required this.total,
    required this.onSelect,
  });

  final Answer answer;
  final String letter;
  final _OptionState state;
  final int position;
  final int total;
  final VoidCallback? onSelect;

  static const double _marker = 28;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final selected = state == _OptionState.selected;
    final (Color border, double width, IconData? icon, Color? iconColor) = switch (state) {
      _OptionState.selected => (colors.primary, 2, Icons.check_circle, colors.primary),
      _OptionState.correct => (calm.green, 2, Icons.check_circle_rounded, calm.green),
      _OptionState.wrong => (calm.today, 2, Icons.cancel_rounded, calm.today),
      _ => (colors.border, 1, null, null),
    };
    final verdict = switch (state) {
      _OptionState.correct => ', đáp án đúng',
      _OptionState.wrong => ', bạn chọn, chưa đúng',
      _ => '',
    };

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected || state == _OptionState.wrong,
      label: 'Phương án $position trên $total: ${answer.content}$verdict',
      excludeSemantics: true,
      child: Opacity(
        opacity: state == _OptionState.faded ? 0.55 : 1,
        child: Material(
          color: selected ? colors.primarySoft : colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(color: border, width: width),
          ),
          child: InkWell(
            onTap: onSelect,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    width: _marker,
                    height: _marker,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? colors.primary : colors.surface,
                      border: Border.all(color: selected ? colors.primary : colors.textDisabled, width: 2),
                    ),
                    child: Text(
                      letter,
                      style: textTheme.labelMedium?.copyWith(
                        color: selected ? Theme.of(context).colorScheme.onPrimary : colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AppGap.md,
                  Expanded(
                    child: Text(
                      answer.content,
                      style: textTheme.bodyLarge?.copyWith(
                        color: selected ? colors.primaryStrong : colors.textPrimary,
                        fontWeight: state == _OptionState.open ? FontWeight.w400 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (icon != null) ...[
                    AppGap.sm,
                    Icon(icon, color: iconColor, size: 24),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Đúng hay chưa, đáp án đúng là gì, và lời giải nếu đề có.
///
/// `liveRegion` để trình đọc màn hình nói kết quả ngay khi server chấm xong,
/// không bắt người học dò xuống tìm.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.check, required this.question});

  final AnswerCheck check;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final correct = check.isCorrect;
    final rightAnswer = question.answers.where((answer) => answer.id == check.correctAnswerId).firstOrNull;
    final title = correct
        ? 'Đúng rồi'
        : rightAnswer == null
            ? 'Chưa đúng'
            : 'Chưa đúng — đáp án là “${rightAnswer.content}”';
    final explanation = check.explanation;
    final onPanel = correct ? calm.onHero : calm.textPrimary;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: AppSpacing.page,
        decoration: BoxDecoration(
          color: correct ? calm.hero : calm.reminder,
          borderRadius: AppRadius.lgAll,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: correct ? calm.onHero : calm.today,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (explanation != null) ...[
              AppGap.xs,
              Text(explanation, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: onPanel, height: 1.45)),
            ],
          ],
        ),
      ),
    );
  }
}
