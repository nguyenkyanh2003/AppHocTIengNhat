import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';
import '../providers/kana_chart_provider.dart';
import '../services/kana_progress_service.dart';
import '../widgets/kana_detail_sheet.dart';
import '../widgets/kana_chart_progress.dart';
import '../widgets/kana_grid.dart';
import '../widgets/kana_guest_invite.dart';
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
      Provider.of<AuthProvider?>(context, listen: false)?.user?.id ?? KanaProgressService.guestKey;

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

  /// Khách học thử về màn đăng nhập. Nút quay lại mặc định đưa về trang cha là
  /// Học tập, nơi khách không vào được.
  static void _backToLogin(BuildContext context) => context.canPop() ? context.pop() : context.go('/login');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chart = context.watch<KanaChartProvider>();
    final guest = KanaGuestInvite.isGuest(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            ContentWidthLimit(
              child: CozyTopBar(title: 'Bảng chữ cái', onLeading: guest ? () => _backToLogin(context) : null),
            ),
            Expanded(
              child: AsyncView<KanaProgress>(
                state: chart.progress,
                onRetry: () => chart.load(userKey),
                builder: (context, progress) => ListView(
                  children: [
                    ContentPane(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KanaScriptToggle(selected: chart.script, onChanged: chart.setScript),
                          const SizedBox(height: 14),
                          KanaChartProgress(
                            progress: progress,
                            script: chart.script,
                            onPractice: (row) => _practice(context, row),
                          ),
                          // Chưa luyện câu nào thì chưa mời: người học thử cần thấy bảng chữ trước.
                          if (progress.streaks.isNotEmpty) const KanaGuestInvite(),
                          const SizedBox(height: 10),
                          Text(
                            'Chạm một chữ để nghe, tập viết hoặc luyện cả hàng. Đọc đúng '
                            '${KanaProgress.learnedStreak} lần liền khi luyện là chữ đó được tô đậm.',
                            style: AppTypography.ui(size: 13, color: colors.textSecondary, height: 1.4),
                          ),
                          for (final section in kanaChart) ...[
                            const SizedBox(height: 22),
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
            ),
          ],
        ),
      ),
    );
  }
}
