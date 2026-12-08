import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/news_provider.dart';
import '../models/news.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';

/// Một bài trong danh sách tin tức.
class NewsListCard extends StatelessWidget {
  const NewsListCard({
    super.key,
    required this.news,
    required this.provider,
  });

  final News news;
  final NewsProvider provider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final saved = provider.isBookmarked(news.id);
    final meta = AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: () => context.push('/news/${news.id}'),
        radius: 20,
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (news.imageUrl != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  news.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: colors.surfaceVariant,
                    child: Center(child: LineIcon(CozyIcon.news, size: 36, color: colors.textDisabled)),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Text(
                      news.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                          size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary, height: 1.35),
                    ),
                  ),
                  if (news.description.isNotEmpty) ...[
                    AppGap.xs,
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.md),
                      child: Text(
                        news.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.45),
                      ),
                    ),
                  ],
                  AppGap.xs,
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (news.level != null) LevelBadge(news.level!, compact: true),
                            Semantics(
                              label: '${news.views} lượt xem',
                              excludeSemantics: true,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  LineIcon(CozyIcon.eye, size: 14, color: colors.textSecondary),
                                  const SizedBox(width: 3),
                                  Text('${news.views}', style: meta),
                                ],
                              ),
                            ),
                            Text(news.timeAgo, style: meta),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: saved ? 'Bỏ lưu bài' : 'Lưu bài',
                        isSelected: saved,
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                          size: 22,
                          color: saved ? colors.primary : colors.textSecondary,
                        ),
                        onPressed: () => provider.toggleBookmark(news.id),
                      ),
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
