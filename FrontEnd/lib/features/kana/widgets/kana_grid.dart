import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';

/// Một phần của bảng chữ cái: tiêu đề, số chữ đã thuộc, và lưới theo hàng.
///
/// Mỗi hàng có nhãn âm ở đầu (a, ka, sa…) và dấu tích sage ở cuối khi thuộc
/// cả hàng. Chữ đã thuộc nằm trên ô giấy viền liền; chữ chưa học là ô viền
/// nét đứt, mực nhạt — như ô vở chưa tô. Dựng bằng `Row` + `Expanded` chứ
/// không `GridView` ô cao cố định: phóng cỡ chữ thì ô cao lên, chữ không tràn.
class KanaSectionGrid extends StatelessWidget {
  const KanaSectionGrid({
    super.key,
    required this.section,
    required this.script,
    required this.progress,
    required this.onTap,
    this.selected,
  });

  final KanaSection section;
  final KanaScript script;
  final KanaProgress progress;
  final ValueChanged<Kana> onTap;

  /// Ô đang mở trong tấm chi tiết, viền sage đậm.
  final Kana? selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
            Text(section.title,
                style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary)),
            Text('${progress.learnedIn(kana, script)}/${kana.length} đã thuộc',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
          ],
        ),
        const SizedBox(height: 10),
        for (final (index, row) in section.rows.indexed) ...[
          if (index > 0) const SizedBox(height: 5),
          _KanaRowView(
            row: row,
            script: script,
            progress: progress,
            selected: selected,
            onTap: onTap,
          ),
        ],
      ],
    );
  }
}

class _KanaRowView extends StatelessWidget {
  const _KanaRowView({
    required this.row,
    required this.script,
    required this.progress,
    required this.selected,
    required this.onTap,
  });

  final KanaRow row;
  final KanaScript script;
  final KanaProgress progress;
  final Kana? selected;
  final ValueChanged<Kana> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final full = row.kana.every((kana) => progress.isLearned(kana.of(script)));
    return Row(
      children: [
        SizedBox(
          width: 30,
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(row.kana.first.romaji,
                  textAlign: TextAlign.center,
                  style: AppTypography.ui(
                      size: AppTypography.caption, weight: FontWeight.w800, color: colors.textSecondary)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (column, cell) in row.cells.indexed) ...[
                if (column > 0) const SizedBox(width: 5),
                Expanded(
                  child: cell == null
                      ? const SizedBox.shrink()
                      : _KanaCell(
                          kana: cell,
                          script: script,
                          learned: progress.isLearned(cell.of(script)),
                          selected: cell == selected,
                          onTap: () => onTap(cell),
                        ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 18,
          child: full
              ? Semantics(
                  label: 'Đã thuộc cả hàng ${row.labelOf(script)}',
                  child: const LineIcon(CozyIcon.check, size: 16, strokeWidth: 2.4, color: AppColors.progress),
                )
              : null,
        ),
      ],
    );
  }
}

class _KanaCell extends StatelessWidget {
  const _KanaCell({
    required this.kana,
    required this.script,
    required this.learned,
    required this.selected,
    required this.onTap,
  });

  final Kana kana;
  final KanaScript script;
  final bool learned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final character = kana.of(script);
    final ink = learned ? colors.textPrimary : colors.textSecondary;
    final radius = BorderRadius.circular(12);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(character, style: AppTypography.japaneseDisplay(size: 22, color: ink).copyWith(height: 1.18)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(kana.romaji,
                  style: AppTypography.ui(size: 10, weight: FontWeight.w700, color: colors.textSecondary, height: 1.2)),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      label: '$character, ${kana.romaji}${learned ? ', đã thuộc' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: learned ? colors.surface : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: learned || selected
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: selected ? colors.primary : colors.border,
                      width: selected ? 2 : 1.5,
                    ),
                  ),
                  child: content,
                )
              : DashedBox(radius: 12, color: colors.border, width: 1.5, child: content),
        ),
      ),
    );
  }
}
