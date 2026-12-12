import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/jlpt_models.dart';
import '../providers/jlpt_exam_provider.dart';
import 'jlpt_choices.dart';

/// Các dòng của một phần thi gồm câu hỏi rời.
///
/// [keyFor] gắn khoá cho từng câu để bảng số câu nhảy tới được.
List<Widget> buildJlptSection(BuildContext context, String title,
    List<JLPTQuestion> questions, String keyPrefix, JLPTExamProvider provider,
    {required int startIndex, required GlobalKey Function(String answerKey) keyFor}) {
  if (questions.isEmpty) return [];
  return [
    _SectionTitle(title),
    for (var idx = 0; idx < questions.length; idx++)
      _QuestionCard(
        key: keyFor('$keyPrefix-$idx'),
        number: startIndex + idx + 1,
        question: questions[idx],
        answerKey: '$keyPrefix-$idx',
        solutionIndex: startIndex + idx,
        provider: provider,
      ),
  ];
}

/// Các dòng của một phần thi gồm nhóm câu hỏi (bài đọc, bài nghe).
List<Widget> buildJlptGroupSection(BuildContext context, String title,
    List<JLPTGroupQuestion> groups, String keyPrefix, JLPTExamProvider provider,
    {required int startIndex,
    required GlobalKey Function(String answerKey) keyFor,
    required Widget Function(String audioPath, String audioName) audioBar}) {
  if (groups.isEmpty) return [];

  // File nghe chung của cả phần: lấy ở nhóm đầu tiên có file.
  final sectionAudio = groups.map((g) => g.groupAudio).firstWhere(
        (audio) => audio != null && audio.isNotEmpty,
        orElse: () => null,
      );

  final widgets = <Widget>[
    _SectionTitle(title, trailing: sectionAudio == null ? null : audioBar(sectionAudio, sectionAudio.split('/').last)),
  ];

  var number = startIndex;
  for (var groupIdx = 0; groupIdx < groups.length; groupIdx++) {
    final group = groups[groupIdx];
    widgets.add(Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: CozyPanel(
        radius: 18,
        color: context.colors.surfaceVariant,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel('Mondai ${group.mondai}'),
            if (group.groupContent != null && group.groupContent!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(group.groupContent!, style: AppTypography.japaneseBody(color: context.colors.textPrimary)),
            ],
          ],
        ),
      ),
    ));
    for (var qIdx = 0; qIdx < group.questions.length; qIdx++) {
      final answerKey = '$keyPrefix-$groupIdx-$qIdx';
      widgets.add(_QuestionCard(
        key: keyFor(answerKey),
        number: number + 1,
        question: group.questions[qIdx],
        answerKey: answerKey,
        solutionIndex: number,
        provider: provider,
      ));
      number++;
    }
  }
  return widgets;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: context.colors.textPrimary)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Một câu: đề, các lựa chọn và — sau khi nộp — lời giải.
///
/// Số câu đánh liên tục cả đề (1 → hết) để khớp với bảng số câu.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    super.key,
    required this.number,
    required this.question,
    required this.answerKey,
    required this.solutionIndex,
    required this.provider,
  });

  final int number;
  final JLPTQuestion question;
  final String answerKey;
  final int solutionIndex;
  final JLPTExamProvider provider;

  @override
  Widget build(BuildContext context) {
    final solutions = provider.solutions;
    final solution = provider.hasSubmitted && solutions.length > solutionIndex ? solutions[solutionIndex] : null;
    final prompt = question.questionText.isNotEmpty ? question.questionText : 'Chọn đáp án đúng';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs + 2),
      child: CozyPanel(
        radius: 18,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$number. $prompt', style: AppTypography.japaneseBody(color: context.colors.textPrimary)),
            const SizedBox(height: AppSpacing.xs),
            JlptChoices(
              choices: question.choices,
              selected: provider.answers[answerKey],
              correct: solution?.correctAnswer,
              onSelect: provider.hasSubmitted ? null : (choice) => provider.setAnswer(answerKey, choice),
            ),
            if (solution?.explanation != null) ...[
              const Divider(height: AppSpacing.xl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, size: 20, color: context.colors.readable(AppColors.warning)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(solution!.explanation!, style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
