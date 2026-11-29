import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/kanji_radical.dart';
import '../providers/kanji_provider.dart';

/// Chuyển giữa "Theo cấp độ" và "Theo bộ thủ".
class KanjiBrowseToggle extends StatelessWidget {
  const KanjiBrowseToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiProvider>();
    return SegmentedButton<KanjiBrowseMode>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: KanjiBrowseMode.list, icon: Icon(Icons.format_list_bulleted_rounded), label: Text('Theo cấp độ')),
        ButtonSegment(value: KanjiBrowseMode.radicals, icon: Icon(Icons.grid_view_rounded), label: Text('Theo bộ thủ')),
      ],
      selected: {provider.mode},
      onSelectionChanged: (selection) => provider.setMode(selection.first),
    );
  }
}

/// Lưới bộ thủ của cấp đang chọn, bộ nhiều chữ trước: học bộ "năng suất"
/// trước thì nhận ra được nhiều chữ nhất. Chạm một bộ để xem các chữ của bộ.
class KanjiRadicalGrid extends StatelessWidget {
  const KanjiRadicalGrid({super.key, required this.radicals});

  final List<KanjiRadical> radicals;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xl),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.82,
      ),
      itemCount: radicals.length,
      itemBuilder: (context, index) => _RadicalTile(radical: radicals[index]),
    );
  }
}

class _RadicalTile extends StatelessWidget {
  const _RadicalTile({required this.radical});

  final KanjiRadical radical;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Bộ ${radical.name}, ${radical.meaning}, ${radical.count} chữ',
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll, side: BorderSide(color: colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.read<KanjiProvider>().selectRadical(radical),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(radical.variant ?? radical.character,
                      style: AppTypography.japaneseDisplay(size: 34, color: colors.textPrimary).copyWith(height: 1.2)),
                ),
                AppGap.xs,
                Text(radical.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                Text(radical.meaning,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary)),
                AppGap.xs,
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(color: colors.primarySoft, borderRadius: AppRadius.pillAll),
                  child: Text('${radical.count} chữ',
                      style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.primaryStrong)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Đầu danh sách chữ của một bộ: bộ đang xem, nghĩa của bộ và mẹo nhớ, nút
/// quay về lưới bộ.
class KanjiRadicalHeader extends StatelessWidget {
  const KanjiRadicalHeader({super.key, required this.radical});

  final KanjiRadical radical;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, 0),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
      decoration: BoxDecoration(color: colors.primarySoft, borderRadius: AppRadius.lgAll),
      child: Row(
        children: [
          Text(radical.variant ?? radical.character,
              style: AppTypography.japaneseDisplay(size: 40, color: colors.primaryStrong).copyWith(height: 1.1)),
          AppGap.md,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bộ ${radical.name} · ${radical.glyphs}',
                    style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary)),
                Text('Chữ có bộ này thường liên quan tới “${radical.meaning}”.',
                    style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.4)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Về danh sách bộ thủ',
            icon: Icon(Icons.close_rounded, color: colors.textSecondary),
            onPressed: () => context.read<KanjiProvider>().selectRadical(null),
          ),
        ],
      ),
    );
  }
}
