import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/xp_reward_note.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../../../app/theme/app_typography.dart';
import '../models/listening.dart';
import '../models/listening_topics.dart';
import 'listening_audio.dart';
import 'listening_review_list.dart';

/// Kết quả lượt nghe: điểm, XP, từng câu kèm đáp án, rồi cả lời thoại để
/// nghe lại — phần học nhiều nhất của một bài nghe nằm ở đây.
class ListeningResultView extends StatelessWidget {
  const ListeningResultView({
    super.key,
    required this.session,
    required this.result,
    required this.audio,
    required this.onAgain,
    required this.onDone,
  });

  final ListeningSession session;
  final ListeningResult result;
  final ListeningAudio audio;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final xp = result.xp;
    final wrong = result.totalQuestions - result.correctCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: result.passed ? YuzuPose.cheer : YuzuPose.sit,
          stamp: result.passed ? '聴' : null,
          height: 210,
          semanticLabel: result.passed ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn nghe lại',
        ),
        DoneHeadline(
          kicker: 'Luyện nghe · ${session.track.titleVi}',
          title: '${result.correctCount}/${result.totalQuestions} câu đúng',
        ),
        DoneNote(result.passed
            ? 'Đạt ${result.score} điểm. Nghe lại các câu bên dưới để nhớ cách nói.'
            : 'Được ${result.score} điểm, cần từ 60 để đạt. Nghe lại $wrong câu còn hụt rồi thử lượt khác.'),
        if (xp != null) ...[
          const SizedBox(height: AppSpacing.lg),
          XpRewardNote(reward: xp, subject: 'bài nghe này'),
        ],
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Xem lại từng câu'),
        const SizedBox(height: 10),
        ListeningReviewList(session: session, result: result, audio: audio),
        if (session.clips.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Lời thoại có furigana'),
          const SizedBox(height: 10),
          ListeningTranscript(clips: session.clips, audio: audio),
          Text(kListeningSource,
              style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary, height: 1.4)),
        ],
        const SizedBox(height: AppSpacing.xl),
        DoneActions(
          primary: 'Nghe lượt khác',
          primaryIcon: CozyIcon.undo,
          onPrimary: onAgain,
          secondary: 'Về danh sách bài nghe',
          onSecondary: onDone,
        ),
      ],
    );
  }
}
