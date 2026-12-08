import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../providers/progress_provider.dart';

/// Số liệu tổng quan ở đầu màn Tiến độ: những ô giấy cao bằng nhau, số to
/// đậm, nhãn nhỏ — sáu ô cùng tầm quan trọng thì không ô nào được rực hơn.
/// Chuỗi ngày có dấu 続 màu đất nung như ở màn "xong bài".
class ProgressStatsOverview extends StatelessWidget {
  const ProgressStatsOverview({super.key, required this.provider});

  final ProgressProvider provider;

  @override
  Widget build(BuildContext context) {
    final stats = provider.stats;
    if (stats == null) return const SizedBox.shrink();

    final tiles = [
      DoneStat('${stats.vocabularyLearned}', 'từ đã học'),
      DoneStat('${stats.kanjiReviewing}', 'Kanji đang ôn'),
      DoneStat('${stats.lessonsCompleted}', 'bài học xong'),
      DoneStat('${stats.exercisesCompleted}', 'bài tập xong'),
      DoneStat(stats.formattedStudyTime, 'thời gian học'),
      DoneStat('${stats.currentStreak}', 'ngày liền', mark: '続'),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      // Ba ô một hàng trên điện thoại, sáu ô một hàng khi đủ rộng.
      final perRow = constraints.maxWidth >= 720 ? 6 : 3;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var start = 0; start < tiles.length; start += perRow) ...[
            if (start > 0) const SizedBox(height: AppSpacing.sm),
            DoneStatRow(stats: tiles.sublist(start, start + perRow)),
          ],
        ],
      );
    });
  }
}
