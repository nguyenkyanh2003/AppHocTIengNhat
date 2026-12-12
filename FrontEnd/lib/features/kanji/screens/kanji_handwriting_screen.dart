import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/kanji.dart';
import '../models/kanji_handwriting.dart';
import '../providers/kanji_handwriting_provider.dart';
import '../services/kanji_service.dart';
import '../widgets/kanji_handwriting_pad.dart';

/// Tìm một chữ Kanji không biết cách đọc: viết vào ô, chọn trong các chữ giống
/// nhất của cấp độ đang chọn. [service] chỉ để test truyền dữ liệu giả.
class KanjiHandwritingScreen extends StatelessWidget {
  const KanjiHandwritingScreen({super.key, required this.level, this.service});

  final String level;
  final KanjiService? service;

  static const levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  /// Đọc `?level=`; giá trị lạ thì tìm trong N5.
  factory KanjiHandwritingScreen.fromQuery(Map<String, String> query) =>
      KanjiHandwritingScreen(level: levels.contains(query['level']) ? query['level']! : 'N5');

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => KanjiHandwritingProvider(service: service)..load(level),
        child: const _HandwritingView(),
      );
}

class _HandwritingView extends StatelessWidget {
  const _HandwritingView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiHandwritingProvider>();
    final colors = context.colors;

    return AppScaffold(
      title: 'Tìm Kanji bằng viết tay',
      body: ContentPane(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            CozySegmentTabs<String>(
              expand: true,
              semanticLabel: 'Trình độ',
              options: [for (final level in KanjiHandwritingScreen.levels) (level, level)],
              selected: provider.level,
              onChanged: provider.load,
            ),
            AppGap.md,
            AsyncView<List<(Kanji, HandwritingShape)>>(
              state: provider.pool,
              compact: true,
              onRetry: () => provider.load(provider.level),
              isEmpty: (pool) => pool.isEmpty,
              emptyTitle: 'Cấp ${provider.level} chưa có nét mẫu',
              emptyMessage: 'Chọn trình độ khác để tìm.',
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: KanjiHandwritingPad(strokes: provider.strokes, onStroke: provider.addStroke),
                      ),
                    ),
                  ),
                  AppGap.sm,
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.sm,
                    children: [
                      TextButton.icon(
                        onPressed: provider.strokes.isEmpty ? null : provider.undo,
                        icon: const LineIcon(CozyIcon.undo, size: 20),
                        label: const Text('Bỏ nét cuối'),
                      ),
                      TextButton.icon(
                        onPressed: provider.strokes.isEmpty ? null : provider.clear,
                        icon: const LineIcon(CozyIcon.close, size: 20),
                        label: const Text('Viết lại'),
                      ),
                    ],
                  ),
                  AppGap.md,
                  Text(
                    provider.strokes.isEmpty
                        ? 'Viết chữ vào ô, càng đủ nét càng đúng. Thứ tự nét không cần chuẩn.'
                        : provider.candidates.isEmpty
                            ? 'Chưa thấy chữ nào gần giống trong ${provider.level}. Viết thêm nét hoặc đổi trình độ.'
                            : 'Chữ giống nhất (${provider.strokes.length} nét)',
                    style: AppTypography.ui(size: 14, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                  AppGap.sm,
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final kanji in provider.candidates)
                        _CandidateTile(kanji: kanji, onTap: () => context.push('/kanji/${kanji.id}')),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({required this.kanji, required this.onTap});

  final Kanji kanji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll, side: BorderSide(color: colors.border, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(kanji.character,
                    style: AppTypography.japaneseDisplay(size: 32, color: colors.textPrimary).copyWith(height: 1.2)),
                if (kanji.hanviet != null)
                  Text(kanji.hanviet!.toUpperCase(),
                      style: AppTypography.ui(size: 11, weight: FontWeight.w700, color: colors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
