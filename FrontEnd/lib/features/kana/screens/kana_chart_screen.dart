import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';
import '../providers/kana_chart_provider.dart';
import '../services/kana_progress_service.dart';
import '../widgets/kana_detail_sheet.dart';
import '../widgets/kana_grid.dart';
import '../widgets/kana_script_toggle.dart';

/// Bảng chữ cái: cửa vào cho người chưa biết chữ nào. Hiragana và katakana,
/// âm cơ bản, âm đục, âm ghép; ô xanh là chữ đã thuộc qua các lượt luyện.
/// Chạm một ô để nghe, tập viết hay luyện cả hàng; nút ghim ở đáy luyện hàng
/// đầu tiên còn chữ chưa thuộc.
///
/// [service] chỉ để test truyền kho tiến độ giả.
class KanaChartScreen extends StatelessWidget {
  const KanaChartScreen({super.key, this.service});

  final KanaProgressService? service;

  /// Tiến độ lưu trên máy theo từng tài khoản (xem [KanaProgressService]).
  static String userKeyOf(BuildContext context) =>
      Provider.of<AuthProvider?>(context, listen: false)?.user?.id ?? 'guest';

  @override
  Widget build(BuildContext context) {
    final userKey = userKeyOf(context);
    return ChangeNotifierProvider(
      create: (_) => KanaChartProvider(service: service)..load(userKey),
      child: _ChartView(userKey: userKey),
    );
  }
}

class _ChartView extends StatelessWidget {
  const _ChartView({required this.userKey});

  final String userKey;

  /// Luyện xong thì đọc lại tiến độ để các ô vừa thuộc đổi màu.
  Future<void> _practice(BuildContext context, KanaRow? row) async {
    final chart = context.read<KanaChartProvider>();
    final query = {
      'script': chart.script.name,
      if (row != null) 'row': '${kanaRows.indexOf(row)}',
    };
    await context.push(Uri(path: '/kana/practice', queryParameters: query).toString());
    await chart.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final chart = context.watch<KanaChartProvider>();

    return AppScaffold(
      title: 'Bảng chữ cái',
      backgroundColor: calm.background,
      body: AsyncView<KanaProgress>(
        state: chart.progress,
        onRetry: () => chart.load(userKey),
        builder: (context, progress) {
          final next = progress.nextRow(chart.script);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    ContentPane(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KanaScriptToggle(selected: chart.script, onChanged: chart.setScript),
                          AppGap.md,
                          Text(
                            'Chạm một chữ để nghe, tập viết hoặc luyện cả hàng. Đọc đúng '
                            '${KanaProgress.learnedStreak} lần liền khi luyện là chữ đó xanh lên.',
                            style: AppTypography.ui(size: 13, color: calm.textSecondary, height: 1.4),
                          ),
                          for (final section in kanaChart) ...[
                            AppGap.xl,
                            KanaSectionGrid(
                              section: section,
                              script: chart.script,
                              progress: progress,
                              onTap: (kana) => showKanaDetail(
                                context,
                                kana: kana,
                                script: chart.script,
                                learned: progress.isLearned(kana.of(chart.script)),
                                onPracticeRow: () =>
                                    _practice(context, kanaRows.firstWhere((row) => row.kana.contains(kana))),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: calm.background,
                  border: Border(top: BorderSide(color: calm.cardBorder)),
                ),
                child: ContentPane(
                  child: FilledButton(
                    onPressed: () => _practice(context, next),
                    style: FilledButton.styleFrom(
                      backgroundColor: calm.green,
                      foregroundColor: calm.onGreen,
                      minimumSize: const Size.fromHeight(52),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
                      textStyle: AppTypography.ui(size: 16, weight: FontWeight.w700),
                    ),
                    child: Text(next == null
                        ? 'Thuộc cả bảng rồi · luyện lại từ đầu'
                        : 'Luyện hàng ${next.labelOf(chart.script)}'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
