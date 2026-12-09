import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/listening.dart';
import 'listening_audio.dart';
import 'listening_player.dart';
import 'listening_ruby_text.dart';

/// Một câu hỏi: đề, khối nghe của đúng đoạn cần nghe, câu đi kèm (có chỗ
/// trống, hoặc câu cần tìm lời đáp / người nói) và các phương án. Chưa chấm ở
/// đây — chấm khi nộp cả bài.
class ListeningQuestionView extends StatelessWidget {
  const ListeningQuestionView({
    super.key,
    required this.question,
    required this.clip,
    required this.audio,
    required this.picked,
    required this.onPick,
  });

  final ListeningQuestion question;
  final ListeningClip? clip;
  final ListeningAudio audio;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = question.type;
    final text = question.text;
    final clip = this.clip;
    final quoted = type == ListeningQuestionType.response || type == ListeningQuestionType.speaker;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizPrompt(
          hint: type.label,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(question.prompt,
                  style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary, height: 1.4)),
              const SizedBox(height: AppSpacing.md),
              if (clip != null) ListeningPlayer(audio: audio, url: clip.playbackUrl, label: 'Nghe đoạn ${clip.index + 1}'),
              if (text != null) ...[
                const SizedBox(height: AppSpacing.md),
                if (quoted)
                  Container(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.sm),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: colors.readable(AppColors.listening), width: 3)),
                    ),
                    child: ListeningRubyText(text),
                  )
                else
                  ListeningRubyText(text),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        QuizChoices(
          choices: question.choices,
          japanese: type.japanese,
          numbered: true,
          stateOf: (index) => index == picked ? QuizChoiceState.selected : QuizChoiceState.open,
          onPick: onPick,
        ),
      ],
    );
  }
}

/// Chân phiên nghe: lùi câu trước, đi câu tiếp, câu cuối thì nộp bài.
class ListeningQuestionBar extends StatelessWidget {
  const ListeningQuestionBar({
    super.key,
    required this.isFirst,
    required this.isLast,
    required this.isSubmitting,
    required this.onPrevious,
    required this.onNext,
    required this.onSubmit,
  });

  final bool isFirst;
  final bool isLast;
  final bool isSubmitting;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, AppSpacing.lg),
        child: Row(
          children: [
            if (!isFirst) ...[
              CozySquareButton(icon: CozyIcon.arrowLeft, tooltip: 'Câu trước', onPressed: onPrevious),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: CozyPrimaryButton(
                label: isLast ? 'Nộp bài' : 'Câu tiếp',
                height: 56,
                busy: isSubmitting,
                leadingIcon: isLast ? CozyIcon.flag : null,
                trailingIcon: isLast ? null : CozyIcon.arrowRight,
                onPressed: isLast ? onSubmit : onNext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
