import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../kanji/models/kanji_strokes.dart';
import '../../kanji/providers/kanji_writing_provider.dart';
import '../../kanji/widgets/kanji_writing_pad.dart';
import '../../kanji/widgets/kanji_writing_panel.dart';
import '../models/kana.dart';
import '../providers/kana_strokes_provider.dart';
import '../services/kana_strokes_service.dart';

/// Tập viết một chữ Kana bằng đúng ô viết của Kanji: viết từng nét, mỗi nét
/// chấm theo nét mẫu KanjiVG; ba mức tô theo mẫu, có gợi ý, tự viết.
///
/// [service] chỉ để test truyền nguồn nét giả.
class KanaWritingScreen extends StatelessWidget {
  const KanaWritingScreen({super.key, required this.character, this.service});

  final String character;
  final KanaStrokesService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => KanaStrokesProvider(service: service)..load(character),
      child: Builder(builder: (context) {
        final provider = context.watch<KanaStrokesProvider>();
        return AppScaffold(
          title: 'Tập viết',
          body: AsyncView<KanjiStrokes?>(
            state: provider.strokes,
            onRetry: () => provider.load(character),
            builder: (context, strokes) => strokes == null
                ? _NoStrokes(character: character)
                : ChangeNotifierProvider(
                    create: (_) => KanjiWritingProvider(strokes: strokes),
                    child: _WritingBody(character: character),
                  ),
          ),
        );
      }),
    );
  }
}

class _WritingBody extends StatelessWidget {
  const _WritingBody({required this.character});

  final String character;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final complete = context.select<KanjiWritingProvider, bool>((provider) => provider.isComplete);
    final kana = allKana.where((kana) => kana.hiragana == character || kana.katakana == character).firstOrNull;

    return SingleChildScrollView(
      // Kéo trong ô viết là vẽ, không phải cuộn trang.
      physics: const ClampingScrollPhysics(),
      child: ContentPane(
        maxWidth: AppContentWidth.form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(character,
                    style: AppTypography.japaneseDisplay(size: 36, color: colors.textPrimary).copyWith(height: 1.1)),
                AppGap.md,
                if (kana != null)
                  Expanded(
                    child: Text(kana.romaji,
                        style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: colors.textSecondary)),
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

/// Âm ghép hay chữ ngoài bảng: nói rõ, không mở một ô viết không chấm được.
class _NoStrokes extends StatelessWidget {
  const _NoStrokes({required this.character});

  final String character;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: AppSpacing.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(character, style: AppTypography.japaneseDisplay(size: 72, color: colors.textPrimary)),
            AppGap.md,
            Text('Chữ này chưa có nét mẫu để tập viết.',
                textAlign: TextAlign.center,
                style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
