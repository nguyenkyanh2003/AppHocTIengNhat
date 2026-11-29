import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/kanji.dart';
import '../models/kanji_strokes.dart';
import '../providers/kanji_detail_provider.dart';
import '../providers/kanji_writing_provider.dart';
import '../services/kanji_service.dart';
import '../widgets/kanji_writing_pad.dart';
import '../widgets/kanji_writing_panel.dart';

/// Luyện viết một chữ Kanji: viết từng nét vào ô, mỗi nét được chấm theo vị
/// trí, hướng và dáng của nét mẫu KanjiVG. Ba mức: tô theo mẫu, có gợi ý, tự
/// viết; sai ba lần ở một nét thì tự hiện gợi ý.
///
/// [service] chỉ để test truyền service giả.
class KanjiWritingScreen extends StatelessWidget {
  const KanjiWritingScreen({super.key, required this.kanjiId, this.service});

  final String kanjiId;
  final KanjiService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => KanjiDetailProvider(service: service)..load(kanjiId),
      child: Builder(builder: (context) {
        final provider = context.watch<KanjiDetailProvider>();
        return AppScaffold(
          title: 'Luyện viết',
          body: AsyncView<Kanji>(
            state: provider.detailState,
            onRetry: () => provider.load(kanjiId),
            builder: (context, kanji) {
              final strokes = KanjiStrokes.parse(kanji.strokeOrderSvg);
              if (strokes == null) return _NoStrokes(kanji: kanji);
              return ChangeNotifierProvider(
                create: (_) => KanjiWritingProvider(strokes: strokes),
                child: _WritingBody(kanji: kanji),
              );
            },
          ),
        );
      }),
    );
  }
}

class _WritingBody extends StatelessWidget {
  const _WritingBody({required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final complete = context.select<KanjiWritingProvider, bool>((provider) => provider.isComplete);

    return SingleChildScrollView(
      // Kéo trong ô viết là vẽ, không phải cuộn trang.
      physics: const ClampingScrollPhysics(),
      child: ContentPane(
        maxWidth: AppContentWidth.form,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(kanji.character,
                    style: AppTypography.japaneseDisplay(size: 36, color: colors.textPrimary).copyWith(height: 1.1)),
                AppGap.md,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kanji.hanviet != null)
                        Text(kanji.hanviet!.toUpperCase(),
                            style: AppTypography.ui(
                                size: 13,
                                weight: FontWeight.w800,
                                color: colors.readable(AppColors.kanjiCoral),
                                letterSpacing: 1.4)),
                      if (kanji.meaning != null)
                        Text(kanji.meaning!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            AppGap.lg,
            const WritingModeSelector(),
            AppGap.lg,
            const WritingStatus(),
            AppGap.md,
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: const AspectRatio(aspectRatio: 1, child: KanjiWritingPad()),
            ),
            AppGap.lg,
            if (complete) const WritingResult() else const WritingActions(),
            AppGap.xl,
            Text(
              'Dữ liệu nét chữ: KanjiVG (kanjivg.tagaini.net) · CC BY-SA 3.0',
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chữ chưa có dữ liệu nét: nói rõ, không mở một ô viết không chấm được.
class _NoStrokes extends StatelessWidget {
  const _NoStrokes({required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: AppSpacing.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(kanji.character, style: AppTypography.japaneseDisplay(size: 72, color: colors.textPrimary)),
            AppGap.md,
            Text('Chữ này chưa có dữ liệu nét viết nên chưa luyện viết được.',
                textAlign: TextAlign.center,
                style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
