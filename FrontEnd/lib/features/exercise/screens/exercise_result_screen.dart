import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/add_to_review.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/models/xp_reward.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/xp_reward_note.dart';
import '../models/exercise.dart';
import '../providers/exercise_provider.dart';
import '../widgets/exercise_answer_review.dart';
import '../widgets/exercise_result_card.dart';

/// Kết quả một lần làm bài.
///
/// Mở lại được bằng URL: [resultId] nằm trên đường dẫn, và server trả kết quả
/// kèm đề đầy đủ (đáp án đúng, lời giải) nên một lần tải là đủ dựng cả phần
/// xem lại.
class ExerciseResultScreen extends StatefulWidget {
  const ExerciseResultScreen({super.key, required this.resultId});

  final String resultId;

  @override
  State<ExerciseResultScreen> createState() => _ExerciseResultScreenState();
}

class _ExerciseResultScreenState extends State<ExerciseResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context.read<ExerciseProvider>().loadResult(widget.resultId);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExerciseProvider>();
    final state = provider.resultOf(widget.resultId);
    if (state.valueOrNull case final result?) {
      return _ResultView(
        result: result,
        reward: provider.rewardOf(widget.resultId),
        reviewAdd: provider.reviewAddOf(widget.resultId),
        onAddToReview: () => provider.addMissedToReview(widget.resultId),
      );
    }
    return AppScaffold(
      title: 'Kết quả',
      body: ContentWidthLimit(
        child: AsyncView<ExerciseResult>(state: state, onRetry: _load, builder: (context, _) => const SizedBox()),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.result, this.reward, required this.reviewAdd, required this.onAddToReview});

  final ExerciseResult result;

  /// XP lượt vừa nộp; `null` khi mở lại kết quả cũ.
  final XpReward? reward;
  final ViewState<int> reviewAdd;
  final VoidCallback onAddToReview;

  @override
  Widget build(BuildContext context) {
    final exercise = result.exercise;
    final missed = result.totalQuestions - result.correctAnswers;
    return Scaffold(
      backgroundColor: context.colors.background,
      body: ContentWidthLimit(
        child: SafeArea(
          child: Column(
            children: [
              CozyTopBar(
                title: 'Kết quả làm bài',
                leading: CozyIcon.close,
                leadingTooltip: 'Về trang chủ',
                onLeading: () => context.go('/home'),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: ContentPane(
                    padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExerciseResultCard(
                          isPassed: result.passed,
                          score: result.score,
                          correctCount: result.correctAnswers,
                          totalQuestions: result.totalQuestions,
                          timeSpent: result.timeSpent,
                          title: exercise?.title,
                        ),
                        if (reward case final reward?) ...[
                          AppGap.lg,
                          XpRewardNote(reward: reward, subject: 'bài này'),
                        ],
                        // Bài tập đã bị xoá thì không còn đề để xem lại hay để ôn.
                        if (exercise != null) ...[
                          if (missed > 0) ...[
                            AppGap.lg,
                            AddToReview(
                              label: 'Đưa $missed câu sai vào lịch ôn',
                              noun: 'câu',
                              state: reviewAdd,
                              onAdd: onAddToReview,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          ExerciseAnswerReview(exercise: exercise, result: result),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        CozyPrimaryButton(label: 'Về trang chủ', onPressed: () => context.go('/home')),
                        const SizedBox(height: 10),
                        // Màn làm bài đã được thay bằng màn này, nên quay lại là về danh sách.
                        CozyOutlineButton(
                          label: 'Danh sách bài tập',
                          height: 54,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
