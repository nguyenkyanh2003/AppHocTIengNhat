import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/kana.dart';
import '../models/kana_quiz.dart';
import '../providers/kana_practice_provider.dart';
import '../services/kana_progress_service.dart';
import '../widgets/kana_practice_summary.dart';
import '../widgets/kana_question_view.dart';
import 'kana_chart_screen.dart';

/// Luyện mặt chữ một hàng: nhìn chữ, chọn cách đọc. [rowIndex] là vị trí trong
/// [kanaRows]; không có thì luyện hàng đầu tiên còn chữ chưa thuộc.
///
/// [service] chỉ để test truyền kho tiến độ giả.
class KanaPracticeScreen extends StatelessWidget {
  const KanaPracticeScreen({super.key, required this.script, this.rowIndex, this.service});

  final KanaScript script;
  final int? rowIndex;
  final KanaProgressService? service;

  /// Đọc `?script=` và `?row=` của đường dẫn; giá trị lạ thì dùng mặc định.
  factory KanaPracticeScreen.fromQuery(Map<String, String> query) {
    final row = int.tryParse(query['row'] ?? '');
    return KanaPracticeScreen(
      script: KanaScript.values.asNameMap()[query['script']] ?? KanaScript.hiragana,
      rowIndex: row != null && row >= 0 && row < kanaRows.length ? row : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userKey = KanaChartScreen.userKeyOf(context);
    final row = rowIndex == null ? null : kanaRows[rowIndex!];

    return ChangeNotifierProvider(
      create: (_) => KanaPracticeProvider(service: service)..start(userKey: userKey, script: script, row: row),
      child: _PracticeView(userKey: userKey),
    );
  }
}

class _PracticeView extends StatelessWidget {
  const _PracticeView({required this.userKey});

  final String userKey;

  @override
  Widget build(BuildContext context) {
    final practice = context.watch<KanaPracticeProvider>();
    final row = practice.row;
    final title = row == null ? 'Luyện mặt chữ' : 'Luyện hàng ${row.labelOf(practice.script)}';
    final asking = practice.current != null;
    final last = practice.index == practice.total - 1;
    void leave() => context.canPop() ? context.pop() : context.go('/kana');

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
      body: AsyncView<List<KanaQuestion>>(
        state: practice.questions,
        onRetry: () => practice.start(userKey: userKey, script: practice.script, row: row),
        builder: (context, _) => QuizBody(children: [
          if (practice.isFinished)
            KanaPracticeSummary(
              correct: practice.correctCount,
              total: practice.total,
              rowLabel: row!.labelOf(practice.script),
              rowLearned: practice.rowLearned,
              rowSize: row.kana.length,
              missed: practice.missed,
              saveError: practice.saveError,
              onAgain: () => practice.start(
                userKey: userKey,
                script: practice.script,
                row: practice.rowLearned == row.kana.length ? null : row,
              ),
              onDone: leave,
            )
          else if (practice.current case final question?)
            KanaQuestionView(
              // Khoá theo vị trí: cùng một chữ được hỏi hai lần trong lượt.
              key: ValueKey(practice.index),
              question: question,
              picked: practice.picked,
              onPick: practice.pick,
            ),
        ]),
      ),
      bottom: asking && practice.isAnswered
          ? QuizNextBar(label: last ? 'Xem kết quả' : 'Câu tiếp', finish: last, onPressed: practice.next)
          : null,
    );
  }
}
