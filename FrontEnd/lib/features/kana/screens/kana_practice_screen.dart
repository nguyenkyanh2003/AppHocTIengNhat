import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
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
    final calm = CalmColors.of(context);
    final practice = context.watch<KanaPracticeProvider>();
    final row = practice.row;

    return AppScaffold(
      title: row == null ? 'Luyện mặt chữ' : 'Luyện hàng ${row.labelOf(practice.script)}',
      backgroundColor: calm.background,
      body: ContentPane(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            AsyncView<List<KanaQuestion>>(
              state: practice.questions,
              onRetry: () => practice.start(userKey: userKey, script: practice.script, row: row),
              builder: (context, _) => practice.isFinished
                  ? KanaPracticeSummary(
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
                      onDone: () => context.canPop() ? context.pop() : context.go('/kana'),
                    )
                  : _QuestionStep(practice: practice),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionStep extends StatelessWidget {
  const _QuestionStep({required this.practice});

  final KanaPracticeProvider practice;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final question = practice.current!;
    final last = practice.index == practice.total - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: LinearProgressIndicator(
                  value: (practice.index + (practice.isAnswered ? 1 : 0)) / practice.total,
                  minHeight: 6,
                  backgroundColor: calm.hero,
                  valueColor: AlwaysStoppedAnimation(calm.green),
                ),
              ),
            ),
            AppGap.md,
            Text('${practice.index + 1}/${practice.total}',
                style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: calm.textSecondary)),
          ],
        ),
        AppGap.lg,
        KanaQuestionView(
          // Khoá theo vị trí: cùng một chữ được hỏi hai lần trong lượt.
          key: ValueKey(practice.index),
          question: question,
          picked: practice.picked,
          onPick: practice.pick,
        ),
        if (practice.isAnswered) ...[
          AppGap.lg,
          FilledButton(
            onPressed: practice.next,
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
