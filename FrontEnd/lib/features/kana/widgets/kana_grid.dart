import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';

/// Một phần của bảng chữ cái: tiêu đề, số chữ đã thuộc, và lưới theo hàng.
///
/// Dựng bằng `Row` + `Expanded` chứ không `GridView` ô cao cố định: ô cao theo
/// chữ, nên phóng cỡ chữ gấp đôi thì ô cao lên thay vì chữ tràn khỏi ô. Chữ đã
/// thuộc nằm trên nền xanh nhạt; trình đọc màn hình nghe được "đã thuộc".
class KanaSectionGrid extends StatelessWidget {
  const KanaSectionGrid({
    super.key,
    required this.section,
    required this.script,
    required this.progress,
    required this.onTap,
  });

  final KanaSection section;
  final KanaScript script;
  final KanaProgress progress;
  final ValueChanged<Kana> onTap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final kana = section.kana.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Wrap: chữ phóng to thì số "đã thuộc" xuống dòng thay vì tràn.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(section.title, style: AppTypography.ui(size: 16, weight: FontWeight.w800, color: calm.textPrimary)),
            Text('${progress.learnedIn(kana, script)}/${kana.length} đã thuộc',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: calm.textSecondary)),
          ],
        ),
        AppGap.sm,
        for (final (index, row) in section.rows.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (column, cell) in row.cells.indexed) ...[
                if (column > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: cell == null
                      ? const SizedBox.shrink()
                      : _KanaCell(
                          kana: cell,
                          script: script,
                          learned: progress.isLearned(cell.of(script)),
                          onTap: () => onTap(cell),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KanaCell extends StatelessWidget {
  const _KanaCell({required this.kana, required this.script, required this.learned, required this.onTap});

  final Kana kana;
  final KanaScript script;
  final bool learned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final character = kana.of(script);
    final ink = learned ? calm.onHero : calm.textPrimary;

    return Semantics(
      button: true,
      label: '$character, ${kana.romaji}${learned ? ', đã thuộc' : ''}',
      excludeSemantics: true,
      child: Material(
        color: learned ? calm.hero : calm.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: learned ? calm.hero : calm.cardBorder),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(character, style: AppTypography.japaneseDisplay(size: 22, color: ink).copyWith(height: 1.15)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(kana.romaji,
                      style: AppTypography.ui(size: 11, weight: FontWeight.w700, color: learned ? ink : calm.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
