import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/grammar_cloze.dart';
import '../providers/grammar_practice_provider.dart';
import '../services/grammar_service.dart';
import '../widgets/grammar_cloze_view.dart';
import '../widgets/grammar_practice_summary.dart';

/// Luyện điền mẫu ngữ pháp của một cấp độ: câu ví dụ bị che phần mẫu, chọn
/// phần còn thiếu. [service] chỉ để test truyền dữ liệu giả.
class GrammarPracticeScreen extends StatelessWidget {
  const GrammarPracticeScreen({super.key, required this.level, this.service});

  final String level;
  final GrammarService? service;

  static const levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  /// Đọc `?level=` của đường dẫn; giá trị lạ thì luyện N5.
  factory GrammarPracticeScreen.fromQuery(Map<String, String> query) =>
      GrammarPracticeScreen(level: levels.contains(query['level']) ? query['level']! : 'N5');

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GrammarPracticeProvider(service: service)..start(level),
      child: const _PracticeView(),
    );
  }
}

class _PracticeView extends StatelessWidget {
  const _PracticeView();

  @override
  Widget build(BuildContext context) {
    final practice = context.watch<GrammarPracticeProvider>();
    final title = 'Điền mẫu ngữ pháp ${practice.level}';
    final asking = practice.current != null;
    final last = practice.index == practice.total - 1;
    void openGrammar(String id) => context.push('/grammar/$id');
    void leave() => context.canPop() ? context.pop() : context.go('/grammar');

    return QuizScaffold(
      header: asking
          ? QuizHeader(
              title: title,
              index: practice.index,
              total: practice.total,
              onClose: leave,
              status: 'Đúng ${practice.correctCount} / ${practice.index + (practice.isAnswered ? 1 : 0)}',
              verdicts: practice.verdicts,
            )
          : ContentWidthLimit(
              child: CozyTopBar(
                title: title,
                leading: CozyIcon.close,
                leadingTooltip: 'Rời phiên luyện',
                onLeading: leave,
              ),
            ),
      body: AsyncView<List<GrammarCloze>>(
        state: practice.questions,
        onRetry: () => practice.start(practice.level),
        isEmpty: (questions) => questions.isEmpty,
        emptyTitle: 'Chưa đủ câu để luyện',
        emptyMessage: 'Các mẫu ${practice.level} chưa có đủ câu ví dụ để tạo một lượt điền. '
            'Thử trình độ khác nhé.',
        emptyIcon: Icons.edit_note_rounded,
        builder: (context, _) => QuizBody(children: [
          if (practice.isFinished)
            GrammarPracticeSummary(
              level: practice.level,
              correct: practice.correctCount,
              total: practice.total,
              missed: practice.missed,
              onOpenGrammar: (grammar) => openGrammar(grammar.id),
              onAgain: () => practice.start(practice.level),
              onDone: leave,
            )
          else if (practice.current case final question?)
            GrammarClozeView(
              key: ValueKey(practice.index),
              question: question,
              picked: practice.picked,
              onPick: practice.pick,
              onOpenGrammar: () => openGrammar(question.grammar.id),
            ),
        ]),
      ),
      bottom: asking && practice.isAnswered
          ? QuizNextBar(label: last ? 'Xem kết quả' : 'Câu tiếp', finish: last, onPressed: practice.next)
          : null,
    );
  }
}
