import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/quick_quiz.dart';
import '../providers/checkpoint_review_provider.dart';
import '../widgets/checkpoint_summary.dart';
import '../widgets/study/study_quiz_step.dart';

/// Chặng ôn trên lộ trình: mười câu chọn nghĩa từ các từ của một nhóm bài vừa
/// học. Đúng từ 80% là qua chặng; từ sai đưa được vào lịch ôn.
///
/// [create] chỉ để test truyền provider dựng sẵn với service giả.
class CheckpointReviewScreen extends StatelessWidget {
  const CheckpointReviewScreen({super.key, required this.lessonIds, this.label = '', this.create});

  final List<String> lessonIds;

  /// "bài 1–4"; rỗng khi không có.
  final String label;
  final CheckpointReviewProvider Function(String userKey)? create;

  /// Đọc `?lessons=a,b,c&label=` của đường dẫn.
  factory CheckpointReviewScreen.fromQuery(Map<String, String> query) => CheckpointReviewScreen(
        lessonIds: [
          for (final id in (query['lessons'] ?? '').split(','))
            if (id.trim().isNotEmpty) id.trim(),
        ],
        label: query['label'] ?? '',
      );

  static String userKeyOf(BuildContext context) =>
      Provider.of<AuthProvider?>(context, listen: false)?.user?.id ?? 'guest';

  @override
  Widget build(BuildContext context) {
    final userKey = userKeyOf(context);
    return ChangeNotifierProvider(
      create: (_) =>
          (create?.call(userKey) ?? CheckpointReviewProvider(lessonIds: lessonIds, userKey: userKey))..load(),
      child: _ReviewView(label: label),
    );
  }
}

class _ReviewView extends StatelessWidget {
  const _ReviewView({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final review = context.watch<CheckpointReviewProvider>();
    final answering = review.quiz.hasData && !review.isFinished;

    return AppScaffold(
      title: label.isEmpty ? 'Chặng ôn' : 'Ôn lại $label',
      backgroundColor: calm.background,
      body: Column(
        children: [
          Expanded(
            child: ContentPane(
              padding: EdgeInsets.zero,
              child: ListView(
                padding: AppSpacing.page,
                children: [
                  AsyncView<List<QuizQuestion>>(
                    state: review.quiz,
                    onRetry: review.load,
                    isEmpty: (questions) => questions.isEmpty,
                    emptyIcon: Icons.menu_book_outlined,
                    emptyTitle: 'Nhóm bài này chưa đủ từ để ôn',
                    emptyMessage: 'Cần ít nhất bốn từ có nghĩa trong các bài của chặng.',
                    builder: (context, questions) => review.isFinished
                        ? CheckpointSummary(
                            correct: review.correctCount,
                            total: questions.length,
                            required: review.required,
                            passed: review.passed,
                            saved: review.saved,
                            missed: review.missed,
                            reviewAdd: review.reviewAdd,
                            onAddToReview: review.addMissedToReview,
                            onRetrySave: review.saveProgress,
                            onAgain: review.restart,
                            onDone: () => context.pop(),
                          )
                        : StudyQuizStep(questions: questions, answerOf: review.answerOf, onAnswer: review.answer),
                  ),
                ],
              ),
            ),
          ),
          if (answering) _FinishBar(review: review),
        ],
      ),
    );
  }
}

/// Nút chấm, ghim dưới đáy: chỉ bấm được khi đã trả lời hết.
class _FinishBar extends StatelessWidget {
  const _FinishBar({required this.review});

  final CheckpointReviewProvider review;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final answered = [for (var q = 0; q < review.questions.length; q++) review.answerOf(q)].whereType<int>().length;

    return SafeArea(
      top: false,
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
        child: FilledButton(
          onPressed: review.allAnswered ? review.finish : null,
          style: FilledButton.styleFrom(
            backgroundColor: calm.green,
            foregroundColor: calm.onGreen,
            minimumSize: const Size.fromHeight(52),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          ),
          child: Text(review.allAnswered
              ? 'Xem kết quả'
              : 'Trả lời hết để xem kết quả ($answered/${review.questions.length})'),
        ),
      ),
    );
  }
}
