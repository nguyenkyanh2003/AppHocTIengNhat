import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/news.dart';

/// Tin liên quan cuối bài: mỗi tin một thẻ giấy — tiêu đề, cấp độ và thời
/// gian, ảnh nhỏ bên phải nếu có. Xếp dọc để đọc tiếp liền mạch với bài.
class RelatedNewsList extends StatelessWidget {
  const RelatedNewsList({super.key, required this.items, required this.onOpen});

  final List<News> items;
  final ValueChanged<News> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, news) in items.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          CozyPanel(
            radius: 14,
            padding: const EdgeInsets.all(12),
            onTap: () => onOpen(news),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        news.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.japaneseDisplay(size: 15, color: colors.textPrimary).copyWith(height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [if (news.level != null) news.level!, news.timeAgo].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (news.imageUrl case final url?) ...[
                  const SizedBox(width: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          SizedBox.square(dimension: 64, child: ColoredBox(color: colors.surfaceVariant)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
