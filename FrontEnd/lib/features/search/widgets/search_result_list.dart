import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/search_result.dart';

/// Kết quả tìm kiếm chia theo nhóm. Server đã trả đúng thứ tự nhóm và xếp
/// độ liên quan trong từng nhóm, nên danh sách giữ nguyên thứ tự đó.
class SearchResultList extends StatelessWidget {
  const SearchResultList({super.key, required this.results, required this.onOpen});

  final List<SearchResult> results;
  final ValueChanged<SearchResult> onOpen;

  @override
  Widget build(BuildContext context) {
    final counts = <SearchResultType, int>{};
    for (final result in results) {
      counts[result.type] = (counts[result.type] ?? 0) + 1;
    }

    final rows = <Widget>[];
    SearchResultType? section;
    for (final result in results) {
      if (result.type != section) {
        section = result.type;
        rows.add(_SectionHeader(type: section, count: counts[section]!));
      }
      rows.add(SearchResultTile(result: result, onTap: () => onOpen(result)));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
      children: rows,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.type, required this.count});

  final SearchResultType type;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        child: Row(
          children: [
            Flexible(
              child: Text(
                type.label,
                style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$count',
              style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textDisabled),
            ),
          ],
        ),
      ),
    );
  }
}

/// Một dòng kết quả: tiêu đề, cách đọc/cấu trúc kèm nghĩa, cấp JLPT nếu có.
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({super.key, required this.result, required this.onTap});

  final SearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = [result.subtitle, result.description]
        .whereType<String>()
        .where((text) => text.isNotEmpty)
        .join(' · ');
    final level = result.level;
    // Từ vựng và kanji là chữ Nhật đứng làm tiêu điểm: đặt bằng mặt chữ Nhật,
    // to hơn tiêu đề bài học hay tin tức vốn là câu tiếng Việt.
    final japaneseTitle = result.type == SearchResultType.vocabulary || result.type == SearchResultType.kanji;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CozyPanel(
        key: ValueKey('search-result-${result.type.key}-${result.id}'),
        onTap: onTap,
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        child: Row(
          children: [
            IconSquare(result.type.icon, color: result.type.color, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: japaneseTitle
                        ? AppTypography.japaneseDisplay(size: 20, weight: FontWeight.w600, color: colors.textPrimary)
                            .copyWith(height: 1.3)
                        : AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            if (level != null) ...[
              const SizedBox(width: AppSpacing.sm),
              LevelBadge(level, compact: true),
            ],
            const SizedBox(width: AppSpacing.xs),
            LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
          ],
        ),
      ),
    );
  }
}

extension on SearchResultType {
  IconData get icon => switch (this) {
        SearchResultType.vocabulary => Icons.spellcheck,
        SearchResultType.kanji => Icons.draw_outlined,
        SearchResultType.lesson => Icons.menu_book_outlined,
        SearchResultType.grammar => Icons.school_outlined,
        SearchResultType.news => Icons.newspaper_outlined,
      };

  Color get color => switch (this) {
        SearchResultType.vocabulary => AppColors.vocabulary,
        SearchResultType.kanji => AppColors.kanji,
        SearchResultType.lesson => AppColors.lesson,
        SearchResultType.grammar => AppColors.grammar,
        SearchResultType.news => AppColors.news,
      };
}
