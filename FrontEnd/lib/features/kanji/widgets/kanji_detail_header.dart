import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kanji.dart';
import '../models/kanji_strokes.dart';
import 'add_kanji_to_deck.dart';
import 'kanji_stroke_canvas.dart';

/// Thanh trên của trang chi tiết: "Kanji · N5", nút nghe cách đọc và nút thêm vào bộ thẻ.
class KanjiDetailHeader extends StatelessWidget {
  const KanjiDetailHeader({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final reading = kanji.kunyomi.isNotEmpty ? kanji.kunyomi.first : kanji.onyomi.firstOrNull;
    return CozyTopBar(
      title: kanji.level == null ? 'Kanji' : 'Kanji · ${kanji.level}',
      trailing: [
        CozyIconButton(
          icon: CozyIcon.speaker,
          tooltip: 'Nghe cách đọc',
          onPressed: () => pronounce(
            context,
            // Bỏ dấu tách okurigana của cách đọc Kun: た.べる → たべる.
            text: (reading ?? kanji.character).replaceAll(RegExp(r'[.\-()（）]'), ''),
          ),
        ),
        CozyIconButton(
          icon: CozyIcon.cards,
          tooltip: 'Thêm vào bộ thẻ của tôi',
          onPressed: () => showAddKanjiToDeck(context, kanji),
        ),
      ],
    );
  }
}

/// Phần đầu trang chi tiết: chữ Kanji lớn trong ô kẻ chữ thập như vở tập viết,
/// bên cạnh là âm Hán Việt gạch chân cát, nghĩa, cấp độ, số nét và bộ thủ.
class KanjiHero extends StatelessWidget {
  const KanjiHero({super.key, required this.kanji, this.strokes});

  final Kanji kanji;

  /// Nét viết của chữ, để ghi số nét và bộ thủ; `null` khi chưa có dữ liệu nét.
  final KanjiStrokes? strokes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(builder: (context, constraints) {
      // Ô chữ 172 như vở tập viết, co lại khi màn hẹp để cột chữ bên cạnh còn chỗ.
      final box = (constraints.maxWidth * 0.46).clamp(112.0, 172.0);
      return Row(
        children: [
          Semantics(
            label: 'Chữ ${kanji.character}',
            excludeSemantics: true,
            child: Container(
              width: box,
              height: box,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border, width: 1.5),
              ),
              child: CustomPaint(
                painter: KanjiGridPainter(color: colors.border),
                child: Center(
                  child: Text(
                    kanji.character,
                    style: AppTypography.japaneseDisplay(size: box * 0.74, color: colors.textPrimary)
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
                if (kanji.hanviet != null) ...[
                  Text('ÂM HÁN VIỆT',
                      style: AppTypography.ui(
                          size: AppTypography.caption,
                          weight: FontWeight.w800,
                          color: colors.textSecondary,
                          letterSpacing: 0.4)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: colors.sand, width: 4)),
                      ),
                      child: Text(
                        kanji.hanviet!.toUpperCase(),
                        style: AppTypography.ui(
                            size: 44, weight: FontWeight.w900, color: colors.textPrimary, height: 1.14, letterSpacing: 2),
                      ),
                    ),
                  ),
                ],
                if (kanji.displayMeaning != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    kanji.isMeaningEnglish ? '${kanji.displayMeaning} (EN)' : kanji.displayMeaning!,
                    style: AppTypography.ui(
                        size: AppTypography.subtitle, weight: FontWeight.w700, color: colors.textPrimary, height: 1.33),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (kanji.level != null) SoftPill(kanji.level!),
                    if (strokes?.count ?? kanji.strokeCount case final count?) SoftPill('$count nét', outlined: true),
                    // Tên bộ Hán Việt từ server ("Bộ Thuỷ 水"), không có thì bộ theo KanjiVG.
                    if (kanji.radical case final radical?)
                      SoftPill('Bộ ${radical.name} ${radical.character}', outlined: true)
                    else if (strokes?.radical case final radical?)
                      SoftPill('Bộ $radical', outlined: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
