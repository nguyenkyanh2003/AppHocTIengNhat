import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:go_router/go_router.dart';

import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/hanviet.dart';
import '../providers/hanviet_quiz_provider.dart';
import '../services/hanviet_service.dart';
import '../widgets/hanviet_question_view.dart';
import '../widgets/hanviet_quiz_intro.dart';
import '../widgets/hanviet_quiz_summary.dart';

/// Đoán nghĩa qua Hán Việt: nhìn chữ và âm Hán Việt, đoán nghĩa. Khoảng một phần tư số câu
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
    final quiz = context.watch<HanvietQuizProvider>();
    // Bộ chọn cấp chỉ ở màn mở đầu và màn kết quả, không bao giờ cạnh một câu đang làm.
    final asking = quiz.hasBegun && quiz.current != null;
    final last = quiz.index == quiz.total - 1;
    void leave() => context.canPop() ? context.pop() : context.go('/study');

    return QuizScaffold(
      header: asking
          ? QuizHeader(
              title: 'Đoán nghĩa qua Hán Việt',
              pill: quiz.level,
              index: quiz.index,
              total: quiz.total,
              onClose: leave,
              status: 'Đúng ${quiz.correctCount} / ${quiz.index + (quiz.isAnswered ? 1 : 0)}',
              verdicts: quiz.verdicts,
            )
          : ContentWidthLimit(
              child: CozyTopBar(
                title: 'Đoán nghĩa qua Hán Việt',
                leading: CozyIcon.close,
                leadingTooltip: 'Rời phiên luyện',
                onLeading: leave,
              ),
            ),
      body: QuizBody(children: [
        if (!asking) ...[
          CozySegmentTabs<String>(
            semanticLabel: 'Cấp JLPT',
            expand: true,
            options: [for (final level in kJlptLevels) (level, level)],
            selected: quiz.level,
            onChanged: (level) {
              if (level != quiz.level) quiz.start(level: level);
            },
          ),
          const SizedBox(height: 18),
        ],
        AsyncView<List<HanvietQuestion>>(
          state: quiz.questions,
          onRetry: quiz.start,
          isEmpty: (questions) => questions.isEmpty,
          emptyTitle: 'Cấp này chưa đủ từ để luyện',
          emptyMessage: 'Chọn một cấp khác ở trên nhé.',
          builder: (context, questions) => quiz.isFinished
              ? HanvietQuizSummary(
                  level: quiz.level,
                  correct: quiz.correctCount,
                  total: quiz.total,
                  missed: quiz.missed,
                  onRestart: quiz.start,
                  onDone: leave,
                  reviewable: quiz.reviewable.length,
                  reviewAdd: quiz.reviewAdd,
                  onAddToReview: quiz.addMissedToReview,
                )
              : !quiz.hasBegun
                  ? HanvietQuizIntro(level: quiz.level, count: questions.length, onBegin: quiz.begin)
                  : HanvietQuestionView(
                      // Khoá theo câu để trạng thái hiển thị không lẫn sang câu sau.
                      key: ValueKey(quiz.current!.id),
                      question: quiz.current!,
                      picked: quiz.picked,
                      onPick: quiz.pick,
                    ),
        ),
      ]),
      bottom: asking && quiz.isAnswered
          ? QuizNextBar(label: last ? 'Xem kết quả' : 'Câu tiếp', finish: last, onPressed: quiz.next)
          : null,
    );
  }
}
