import 'package:flutter/material.dart';

import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Điểm, số câu đúng và thời gian của một lần làm bài — cùng khoảnh khắc
/// "xong rồi" với phiên học bài: Yuzu, vầng cát, rồi điểm số.
///
/// Đạt thì Yuzu reo và con dấu 合 (đỗ) đóng xuống; chưa đạt thì Yuzu ngồi yên,
/// không đóng dấu — kết quả nói thật, nhưng không trách.
class ExerciseResultCard extends StatelessWidget {
  const ExerciseResultCard({
    super.key,
    required this.isPassed,
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    required this.timeSpent,
    this.title,
  });

  final bool isPassed;
  final double score;
  final int correctCount;
  final int totalQuestions;
  final int timeSpent;

  /// Tên bài tập, làm dòng nhãn trên câu kết luận.
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: isPassed ? YuzuPose.cheer : YuzuPose.sit,
          stamp: isPassed ? '合' : null,
          height: 240,
          semanticLabel: isPassed ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu ngồi cạnh bạn',
        ),
        DoneHeadline(
          kicker: title,
          title: isPassed ? 'Chúc mừng! Bạn đã đạt' : 'Chưa đạt — làm lại nhé',
        ),
        const SizedBox(height: 18),
        DoneStatRow(stats: [
          DoneStat(score.toStringAsFixed(0), 'điểm'),
          DoneStat('$correctCount/$totalQuestions', 'câu đúng'),
          DoneStat(_formatTime(timeSpent), 'thời gian'),
        ]),
      ],
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}
