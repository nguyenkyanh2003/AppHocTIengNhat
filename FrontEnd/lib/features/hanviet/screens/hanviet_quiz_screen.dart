import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/hanviet.dart';
import '../providers/hanviet_quiz_provider.dart';
import '../services/hanviet_service.dart';
import '../widgets/hanviet_question_view.dart';
import '../widgets/hanviet_quiz_summary.dart';

/// Cầu Hán Việt: nhìn chữ và âm Hán Việt, đoán nghĩa. Khoảng một phần tư số câu
/// là "bẫy" — âm Hán Việt dẫn tới một nghĩa tiếng Việt quen mà sai.
///
/// Cấp mặc định theo trình độ trong hồ sơ; [service] chỉ để test truyền service giả.
class HanvietQuizScreen extends StatelessWidget {
  const HanvietQuizScreen({super.key, this.service});

  final HanvietService? service;

  @override
  Widget build(BuildContext context) {
    final userLevel = Provider.of<AuthProvider?>(context, listen: false)?.user?.currentLevel;
    final level = normalizeJlptLevel(userLevel) ?? kJlptLevels.first;

    return ChangeNotifierProvider(
      create: (_) => HanvietQuizProvider(service: service)..start(level: level),
      child: const _QuizView(),
    );
  }
}

class _QuizView extends StatelessWidget {
  const _QuizView();

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final quiz = context.watch<HanvietQuizProvider>();

    return AppScaffold(
      title: 'Cầu Hán Việt',
      backgroundColor: calm.background,
      body: ContentPane(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            _LevelPicker(selected: quiz.level, onSelected: (level) => quiz.start(level: level)),
            AppGap.lg,
            AsyncView<List<HanvietQuestion>>(
              state: quiz.questions,
              onRetry: quiz.start,
              isEmpty: (questions) => questions.isEmpty,
              emptyTitle: 'Cấp này chưa đủ từ để luyện',
              emptyMessage: 'Chọn một cấp khác ở trên nhé.',
              builder: (context, _) => quiz.isFinished
                  ? HanvietQuizSummary(
                      correct: quiz.correctCount,
                      total: quiz.total,
                      missed: quiz.missed,
                      onRestart: quiz.start,
                      reviewable: quiz.reviewable.length,
                      reviewAdd: quiz.reviewAdd,
                      onAddToReview: quiz.addMissedToReview,
                    )
                  : _QuestionStep(quiz: quiz),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionStep extends StatelessWidget {
  const _QuestionStep({required this.quiz});

  final HanvietQuizProvider quiz;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final question = quiz.current!;
    final last = quiz.index == quiz.total - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: (quiz.index + (quiz.isAnswered ? 1 : 0)) / quiz.total),
                  duration: AppDurations.normal,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: calm.hero,
                    valueColor: AlwaysStoppedAnimation(calm.warm),
                  ),
                ),
              ),
            ),
            AppGap.md,
            Text('${quiz.index + 1}/${quiz.total}',
                style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: calm.textSecondary)),
          ],
        ),
        AppGap.lg,
        HanvietQuestionView(
          // Khoá theo câu để trạng thái hiển thị không lẫn sang câu sau.
          key: ValueKey(question.id),
          question: question,
          picked: quiz.picked,
          onPick: quiz.pick,
        ),
        if (quiz.isAnswered) ...[
          AppGap.lg,
          FilledButton(
            onPressed: quiz.next,
            style: FilledButton.styleFrom(
              backgroundColor: calm.green,
              foregroundColor: calm.onGreen,
              minimumSize: const Size.fromHeight(52),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
              textStyle: AppTypography.ui(size: 16, weight: FontWeight.w700),
            ),
            child: Text(last ? 'Xem kết quả' : 'Câu tiếp'),
          ),
        ],
      ],
    );
  }
}

class _LevelPicker extends StatelessWidget {
  const _LevelPicker({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final level in kJlptLevels)
          ChoiceChip(
            label: Text(level),
            selected: level == selected,
            // Không truyền null cho chip đang chọn: null làm chip trông như bị khoá.
            onSelected: (_) {
              if (level != selected) onSelected(level);
            },
          ),
      ],
    );
  }
}
