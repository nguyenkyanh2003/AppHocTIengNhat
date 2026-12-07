import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import 'home_layout.dart';

/// "Góc học tập": tám lối tắt tới các mảng học, lưới 4 cột.
///
/// Mỗi ô là một ô giấy trắng ngà mang một chữ Nhật đại diện (本, あ, 漢...) và
/// tên mục; cả ô là một vùng bấm trọn vẹn.
class StudyCorner extends StatelessWidget {
  const StudyCorner({super.key});

  static const _columns = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      // Lộ trình chứ không phải danh sách bài: từ Trang chủ, "Bài học" nghĩa là
      // "mình đang ở đâu, học gì tiếp", còn tra bài theo chủ đề nằm ở hub Học.
      _Item(l10n.menuLesson, '/roadmap', StudyCornerTone.lesson, '本'),
      _Item(l10n.menuVocabulary, '/vocabulary', StudyCornerTone.vocabulary, 'あ'),
      _Item(l10n.menuKanji, '/kanji', StudyCornerTone.kanji, '漢'),
      _Item(l10n.menuExercise, '/exercise', StudyCornerTone.exercise, '練'),
      _Item(l10n.menuJlpt, '/jlpt', StudyCornerTone.jlpt, '試'),
      _Item(l10n.menuStudyGroup, '/study-groups', StudyCornerTone.group, '友'),
      _Item(l10n.menuNotebook, '/notebook', StudyCornerTone.notebook, '帳'),
      // 越 trong 漢越 (Hán Việt): cầu từ âm Hán Việt người Việt đã biết sang nghĩa.
      _Item(l10n.menuHanviet, '/hanviet', StudyCornerTone.hanviet, '越'),
    ];

    final rows = <Widget>[];
    for (var start = 0; start < items.length; start += _columns) {
      final row = items.skip(start).take(_columns).toList();
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 16));
      rows.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in row) Expanded(child: _Tile(item: item)),
          // Hàng cuối thiếu ô thì chừa chỗ trống, để cột vẫn thẳng hàng trên.
          for (var i = row.length; i < _columns; i++) const Spacer(),
        ],
      ));
    }

    return Column(children: rows);
  }
}

class _Item {
  const _Item(this.label, this.route, this.tone, this.glyph);

  final String label;
  final String route;
  final StudyCornerTone tone;

  /// Một chữ Nhật đại diện cho mục, thay cho icon: 本 sách, 漢 Hán tự...
  final String glyph;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final ink = calm.tiles[item.tone]!;

    return Semantics(
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(item.route),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
              minHeight: HomeLayout.minTap, minWidth: HomeLayout.minTap),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: homeCardDecoration(calm, radius: AppRadius.lg),
                  child: Text(
                    item.glyph,
                    style: AppTypography.japaneseDisplay(
                            size: 22, weight: FontWeight.w700, color: ink)
                        .copyWith(height: 1),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                      size: 13,
                      weight: FontWeight.w600,
                      color: calm.textPrimary,
                      height: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
