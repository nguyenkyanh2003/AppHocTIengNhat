import 'package:flutter/material.dart';
import '../providers/jlpt_exam_provider.dart';
import '../models/jlpt_models.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Các dòng của một phần thi gồm câu hỏi rời.
List<Widget> buildJlptSection(BuildContext context, String title,
    List<JLPTQuestion> questions, String keyPrefix, JLPTExamProvider provider,
    {required int startIndex}) {
  if (questions.isEmpty) return [];
  return [
    Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.sm),
      child: Text(title,
          style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: context.colors.textPrimary)),
    ),
    ...questions.asMap().entries.map((entry) {
      final idx = entry.key;
      final q = entry.value;
      final key = '$keyPrefix-$idx';
      final selected = provider.answers[key];
      final solutionIdx = startIndex + idx;
      final hasResult =
          provider.result != null && provider.solutions.length > solutionIdx;
      final solution = hasResult ? provider.solutions[solutionIdx] : null;
      final correctIdx = solution?.correctAnswer;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs + 2),
        child: CozyPanel(
          radius: 18,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${idx + 1}. ${q.questionText}', style: AppTypography.japaneseBody(color: context.colors.textPrimary)),
              const SizedBox(height: 8),
              ...q.choices.asMap().entries.map((c) {
                final cid = c.key;
                final isUserChoice = selected == cid;
                final isCorrectChoice = hasResult && correctIdx == cid;
                Color? fill;
                if (hasResult) {
                  if (isCorrectChoice) {
                    fill = AppColors.success.withValues(alpha: 0.12);
                  } else if (isUserChoice) {
                    fill = AppColors.error.withValues(alpha: 0.12);
                  }
                }
                return RadioListTile<int>(
                  value: cid,
                  groupValue: selected,
                  onChanged: provider.hasSubmitted
                      ? null
                      : (v) => provider.setAnswer(key, v ?? 0),
                  title: Text(c.value),
                  activeColor:
                      hasResult && isCorrectChoice ? AppColors.success : null,
                  tileColor: fill,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  secondary: hasResult
                      ? Icon(
                          isCorrectChoice
                              ? Icons.check_circle_outline
                              : (isUserChoice
                                  ? Icons.cancel_outlined
                                  : Icons.radio_button_unchecked),
                          color: isCorrectChoice
                              ? context.colors.readable(AppColors.success)
                              : (isUserChoice
                                  ? context.colors.error
                                  : context.colors.textSecondary),
                        )
                      : null,
                );
              }).toList(),
              if (hasResult && solution?.explanation != null) ...[
                const Divider(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline,
                        size: 20,
                        color: context.colors.readable(AppColors.warning)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        solution!.explanation!,
                        style: TextStyle(
                            fontSize: AppTypography.caption,
                            color: context.colors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }).toList(),
  ];
}

/// Các dòng của một phần thi gồm nhóm câu hỏi và file nghe.
List<Widget> buildJlptGroupSection(BuildContext context, String title,
    List<JLPTGroupQuestion> groups, String keyPrefix, JLPTExamProvider provider,
    {required int startIndex,
    required Widget Function(String audioPath, String audioName) audioBar}) {
  if (groups.isEmpty) return [];

  final widgets = <Widget>[];

  // Tìm file audio chung cho section (chỉ lấy từ group đầu tiên có audio)
  String? sectionAudio;
  String? sectionAudioName;
  for (var g in groups) {
    if (g.groupAudio != null && g.groupAudio!.isNotEmpty) {
      sectionAudio = g.groupAudio;
      sectionAudioName = g.groupAudio!.split('/').last;
      break;
    }
  }

  // Header với audio player widget (nếu có)
  widgets.add(
    Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: context.colors.textPrimary)),
          if (sectionAudio != null) audioBar(sectionAudio, sectionAudioName!),
        ],
      ),
    ),
  );

  int questionCounter = startIndex;

  for (var groupIdx = 0; groupIdx < groups.length; groupIdx++) {
    final group = groups[groupIdx];

    // Hiển thị nội dung nhóm (bài đọc) - KHÔNG hiện audio ở đây
    widgets.add(
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: CozyPanel(
          radius: 18,
          color: context.colors.surfaceVariant,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel('Mondai ${group.mondai}'),
              if (group.groupContent != null &&
                  group.groupContent!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  group.groupContent!,
                  style: AppTypography.japaneseBody(color: context.colors.textPrimary),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    // Hiển thị các câu hỏi trong nhóm
    for (var qIdx = 0; qIdx < group.questions.length; qIdx++) {
      final q = group.questions[qIdx];
      final key = '$keyPrefix-$groupIdx-$qIdx';
      final selected = provider.answers[key];
      final solutionIdx = questionCounter;
      final hasResult =
          provider.result != null && provider.solutions.length > solutionIdx;
      final solution = hasResult ? provider.solutions[solutionIdx] : null;
      final correctIdx = solution?.correctAnswer;

      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs + 2),
          child: CozyPanel(
            radius: 18,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q.questionText.isNotEmpty
                    ? q.questionText
                    : 'Câu ${qIdx + 1}'),
                const SizedBox(height: 8),
                ...q.choices.asMap().entries.map((c) {
                  final cid = c.key;
                  final isUserChoice = selected == cid;
                  final isCorrectChoice = hasResult && correctIdx == cid;
                  Color? fill;
                  if (hasResult) {
                    if (isCorrectChoice) {
                      fill = AppColors.success.withValues(alpha: 0.12);
                    } else if (isUserChoice) {
                      fill = AppColors.error.withValues(alpha: 0.12);
                    }
                  }
                  return RadioListTile<int>(
                    value: cid,
                    groupValue: selected,
                    onChanged: provider.hasSubmitted
                        ? null
                        : (v) => provider.setAnswer(key, v ?? 0),
                    title: Text(c.value),
                    activeColor:
                        hasResult && isCorrectChoice ? AppColors.success : null,
                    tileColor: fill,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    secondary: hasResult
                        ? Icon(
                            isCorrectChoice
                                ? Icons.check_circle_outline
                                : (isUserChoice
                                    ? Icons.cancel_outlined
                                    : Icons.radio_button_unchecked),
                            color: isCorrectChoice
                                ? AppColors.success
                                : (isUserChoice
                                    ? context.colors.error
                                    : context.colors.textSecondary),
                          )
                        : null,
                  );
                }).toList(),
                if (hasResult && solution?.explanation != null) ...[
                  const Divider(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline,
                          size: 20,
                          color: context.colors.readable(AppColors.warning)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          solution!.explanation!,
                          style: TextStyle(
                              fontSize: AppTypography.caption,
                              color: context.colors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );

      questionCounter++;
    }
  }

  return widgets;
}
