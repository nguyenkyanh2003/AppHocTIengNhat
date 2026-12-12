import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/news_provider.dart';
import '../models/news.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import 'ai_written_tag.dart';

/// Một bài trong danh sách tin tức: ảnh minh hoạ, tiêu đề, mô tả, rồi cấp độ,
/// nhãn "AI soạn" và ngày đăng.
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
            if (news.imageUrl case final url?)
              AspectRatio(
                aspectRatio: 16 / 9,
                // Ảnh gốc rộng gần 3000 điểm ảnh: giải mã đúng cỡ đang hiện để
                // danh sách dài không ngốn bộ nhớ.
                child: LayoutBuilder(
                  builder: (context, constraints) => Image.network(
                    url,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    cacheWidth: (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: colors.surfaceVariant,
                      child: Center(child: LineIcon(CozyIcon.news, size: 36, color: colors.textDisabled)),
                    ),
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
                            const AiWrittenTag(),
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
