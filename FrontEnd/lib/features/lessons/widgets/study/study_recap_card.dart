import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';

/// "Bài này có gì": vài dòng gói lại bài vừa học, đặt ở màn hoàn thành.
///
/// Con số (6/8 từ đã nhớ) cho biết đã làm bao nhiêu; thẻ này cho biết đã học
/// *cái gì* — việc làm được ngoài đời, các từ và chữ Hán vừa gặp. Người học
/// rời bài với một bản tóm tắt để nhớ, không chỉ với một điểm số.
///
/// Không có mục tiêu, từ hay chữ Hán nào thì không dựng gì, để màn hoàn thành
/// không có một khung rỗng.
class StudyRecapCard extends StatelessWidget {
  const StudyRecapCard({
    super.key,
    this.goals = const [],
    this.words = const [],
    this.kanji = const [],
  });

  /// Việc làm được sau bài ("Hỏi đường tới nhà ga").
  final List<String> goals;

  /// Từ của bài dạng "駅 · nhà ga".
  final List<String> words;

  /// Chữ Hán của bài, mỗi phần tử một chữ.
  final List<String> kanji;

  /// Hơn chừng này từ thì thẻ thành danh sách đọc chứ không còn là tóm tắt.
  static const maxWords = 6;

  bool get isEmpty => goals.isEmpty && words.isEmpty && kanji.isEmpty;

  @override
  Widget build(BuildContext context) {
    if (isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final shownWords = words.take(maxWords).toList();
    final hiddenWords = words.length - shownWords.length;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bài này có gì',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          if (goals.isNotEmpty) ...[
            AppGap.md,
            for (final goal in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 20, color: colors.readable(AppColors.success)),
                    AppGap.sm,
                    Expanded(child: Text(goal, style: textTheme.bodyMedium)),
                  ],
                ),
              ),
          ],
          if (shownWords.isNotEmpty) ...[
            AppGap.md,
            Text('Từ vựng', style: textTheme.labelLarge?.copyWith(color: colors.textSecondary)),
            AppGap.sm,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final word in shownWords) _Chip(text: word),
                if (hiddenWords > 0) _Chip(text: '+$hiddenWords từ'),
              ],
            ),
          ],
          if (kanji.isNotEmpty) ...[
            AppGap.md,
            Text('Chữ Hán', style: textTheme.labelLarge?.copyWith(color: colors.textSecondary)),
            AppGap.xs,
            Text(kanji.join('  '),
                style: AppTypography.japaneseDisplay(
                    size: AppTypography.headline, color: colors.textPrimary)),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(text, style: AppTypography.japaneseReading(color: colors.textPrimary)),
    );
  }
}
