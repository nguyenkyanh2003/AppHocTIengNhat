import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/state/view_state.dart';
import '../../../../shared/widgets/cozy_controls.dart';
import '../../../../shared/widgets/cozy_done.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../models/lesson_progress.dart';
import '../lesson_action_button.dart';
import 'study_recap_card.dart';

/// Kết quả phiên học — XP thật vừa nhận, số từ và chữ Hán đã nhớ, điểm kiểm
/// tra, thẻ "Bài này có gì" — và hai lối đi tiếp: làm bài tập của bài, hoặc quay về trang bài học.
///
/// Chỉ ăn mừng sau khi server đã lưu xong; lưu lỗi thì nói rõ và cho thử lại,
/// không hiện "Chúc mừng" cho một bài chưa được ghi nhận.
///
/// Đây là đỉnh của phiên học, và quy tắc đỉnh–cuối nói đây là thứ người học
/// nhớ lại. Nên Yuzu có mặt, và số XP chạy từ 0 lên — một chuyển động duy nhất,
/// không phải một màn ăn mừng ồn ào.
class StudyFinishStep extends StatelessWidget {
  const StudyFinishStep({
    super.key,
    required this.completion,
    required this.xpEarned,
    required this.learnedWords,
    required this.totalWords,
    required this.learnedKanji,
    required this.totalKanji,
    required this.quizCorrect,
    required this.quizTotal,
    required this.onRetry,
    required this.onExercises,
    required this.onDone,
    this.recap = const StudyRecapCard(),
    this.kicker,
    this.stamp,
  });

  /// Dòng nhãn trên câu chúc ("Bài 7 · Gia đình tôi").
  final String? kicker;

  /// Chữ Hán đại diện của bài, đóng thành con dấu.
  final String? stamp;

  final ViewState<LessonProgress> completion;

  /// XP nhận được trong phiên, `null` khi chưa đọc được số dư mới.
  final int? xpEarned;
  final int learnedWords;
  final int totalWords;
  final int learnedKanji;
  final int totalKanji;
  final int quizCorrect;
  final int quizTotal;
  final VoidCallback onRetry;
  final VoidCallback onExercises;
  final VoidCallback onDone;

  /// "Bài này có gì" — rỗng thì không dựng gì.
  final StudyRecapCard recap;

  List<DoneStat> get stats => [
        if (totalWords > 0) DoneStat('$learnedWords/$totalWords', 'từ đã nhớ'),
        if (totalKanji > 0) DoneStat('$learnedKanji/$totalKanji', 'chữ Hán đã nhớ'),
        if (quizTotal > 0) DoneStat('$quizCorrect/$quizTotal', 'câu đúng'),
      ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return switch (completion) {
      ViewFailure(:final message) => Column(
          children: [
            Icon(Icons.cloud_off, size: 56, color: context.colors.error),
            AppGap.lg,
            Text(message, style: textTheme.bodyLarge, textAlign: TextAlign.center),
            AppGap.xl,
            LessonActionButton(label: 'Lưu lại kết quả', icon: Icons.refresh, onPressed: onRetry),
          ],
        ),
      ViewData() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DoneHero(stamp: stamp),
            DoneHeadline(kicker: kicker, title: 'Xong rồi. Hôm nay ổn lắm.', xp: xpEarned),
            if (stats.isNotEmpty) ...[
              const SizedBox(height: 18),
              DoneStatRow(stats: stats),
            ],
            if (!recap.isEmpty) ...[
              AppGap.xl,
              recap,
            ],
            const SizedBox(height: AppSpacing.xl),
            CozyOutlineButton(
              label: 'Làm bài tập của bài này',
              leadingIcon: CozyIcon.pencil,
              height: 56,
              onPressed: onExercises,
            ),
            const SizedBox(height: 10),
            CozyPrimaryButton(label: 'Về trang bài học', height: 56, onPressed: onDone),
          ],
        ),
      _ => Column(
          children: [
            const CircularProgressIndicator(),
            AppGap.lg,
            Text('Đang lưu kết quả bài học…', style: textTheme.bodyMedium),
          ],
        ),
    };
  }
}
