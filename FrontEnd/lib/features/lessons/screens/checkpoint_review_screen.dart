import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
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

  /// Mở thẳng bằng địa chỉ (tải lại trang trên web) thì không có gì để pop.
  void _leave(BuildContext context) => context.canPop() ? context.pop() : context.go('/roadmap');

  @override
  Widget build(BuildContext context) {
    final review = context.watch<CheckpointReviewProvider>();
    final answering = review.questions.isNotEmpty && !review.isFinished;
    final total = review.questions.length;
    final answered = [for (var q = 0; q < total; q++) review.answerOf(q)].whereType<int>().length;

    return QuizScaffold(
      header: ContentWidthLimit(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CozyTopBar(
              title: label.isEmpty ? 'Chặng ôn' : 'Ôn lại $label',
              leading: CozyIcon.close,
              leadingTooltip: 'Rời chặng ôn',
              onLeading: () => _leave(context),
            ),
            if (answering)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, AppSpacing.xs),
                child: SegmentBar(
                  total: total,
                  done: answered,
                  height: 6,
                  semanticLabel: 'Đã trả lời $answered trên $total câu',
                ),
              ),
          ],
        ),
      ),
      body: AsyncView<List<QuizQuestion>>(
        state: review.quiz,
        onRetry: review.load,
        isEmpty: (questions) => questions.isEmpty,
        emptyIcon: Icons.menu_book_outlined,
        emptyTitle: 'Nhóm bài này chưa đủ từ để ôn',
        emptyMessage: 'Cần ít nhất bốn từ có nghĩa trong các bài của chặng.',
        builder: (context, questions) => QuizBody(children: [
          if (review.isFinished)
            CheckpointSummary(
              label: label,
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
              onDone: () => _leave(context),
            )
          else
            StudyQuizStep(questions: questions, answerOf: review.answerOf, onAnswer: review.answer),
        ]),
      ),
      // Nút chấm ghim dưới đáy: chỉ bấm được khi đã trả lời hết.
      bottom: answering
          ? QuizNextBar(
              label: review.allAnswered ? 'Xem kết quả' : 'Trả lời hết để xem kết quả ($answered/$total)',
              finish: true,
              onPressed: review.allAnswered ? review.finish : null,
            )
          : null,
    );
  }
}
