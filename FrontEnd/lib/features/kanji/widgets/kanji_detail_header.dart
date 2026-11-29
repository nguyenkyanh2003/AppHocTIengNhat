import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kanji.dart';
import '../models/kanji_strokes.dart';
import 'kanji_stroke_canvas.dart';

/// Thanh trên của trang chi tiết: liền màu nền giấy, tiêu đề là cấp độ của
/// chữ, nút nghe cách đọc ở bên phải.
class KanjiDetailHeader extends StatelessWidget {
  const KanjiDetailHeader({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final reading = kanji.kunyomi.isNotEmpty ? kanji.kunyomi.first : kanji.onyomi.firstOrNull;
    return SliverAppBar(
      pinned: true,
      title: Text(kanji.level == null ? 'Kanji' : 'Kanji ${kanji.level}'),
      actions: [
        IconButton(
          tooltip: 'Nghe cách đọc',
          icon: const Icon(Icons.volume_up_outlined),
          onPressed: () => pronounce(
            context,
            // Bỏ dấu tách okurigana của cách đọc Kun: た.べる → たべる.
            text: (reading ?? kanji.character).replaceAll(RegExp(r'[.\-()（）]'), ''),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}

/// Phần đầu trang chi tiết: chữ Kanji lớn trong ô kẻ chữ thập như vở tập viết,
/// bên cạnh là Hán Việt, nghĩa và cấp độ; [footer] (nút thêm vào ôn tập) ở dưới.
class KanjiHero extends StatelessWidget {
  const KanjiHero({super.key, required this.kanji, this.strokes, this.footer});

  final Kanji kanji;

  /// Nét viết của chữ, để ghi số nét và bộ thủ; `null` khi chưa có dữ liệu nét.
  final KanjiStrokes? strokes;
  final Widget? footer;

  static const double _box = 148;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = colors.readable(AppColors.kanjiCoral);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                label: 'Chữ ${kanji.character}',
                excludeSemantics: true,
                child: Container(
                  width: _box,
                  height: _box,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: colors.border, width: 1.5),
                  ),
                  child: CustomPaint(
                    painter: KanjiGridPainter(color: colors.border),
                    child: Center(
                      child: Text(
                        kanji.character,
                        style: AppTypography.japaneseDisplay(size: 100, color: colors.textPrimary)
                            .copyWith(height: 1),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kanji.hanviet != null)
                      Text(
                        kanji.hanviet!.toUpperCase(),
                        style: AppTypography.ui(
                            size: 14, weight: FontWeight.w800, color: accent, letterSpacing: 1.6),
                      ),
                    if (kanji.displayMeaning != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        kanji.isMeaningEnglish ? '${kanji.displayMeaning} (EN)' : kanji.displayMeaning!,
                        style: AppTypography.ui(
                            size: 20, weight: FontWeight.w800, color: colors.textPrimary, height: 1.3),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (kanji.level != null) _Chip(kanji.level!, highlighted: true),
                        if (strokes?.count ?? kanji.strokeCount case final count?) _Chip('$count nét'),
                        // Tên bộ Hán Việt từ server ("Bộ Thủy 水"), không có thì bộ theo KanjiVG.
                        if (kanji.radical case final radical?)
                          _Chip('Bộ ${radical.name} ${radical.character}')
                        else if (strokes?.radical case final radical?)
                          _Chip('Bộ $radical'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 18),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// Nhãn nhỏ dưới nghĩa: cấp độ (nền sage nhạt), số nét, bộ thủ (viền mảnh).
class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.highlighted = false});

  final String text;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted ? colors.primarySoft : colors.surface,
        borderRadius: AppRadius.mdAll,
        border: highlighted ? null : Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: AppTypography.ui(
            size: 12, weight: FontWeight.w800, color: highlighted ? colors.primaryStrong : colors.textPrimary),
      ),
    );
  }
}
