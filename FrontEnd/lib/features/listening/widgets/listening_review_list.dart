import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/listening.dart';
import 'listening_audio.dart';
import 'listening_player.dart';
import 'listening_ruby_text.dart';

/// Xem lại từng câu sau khi nộp: chọn gì, đáp án là gì, và câu thoại gốc có
/// furigana để nghe lại đúng đoạn còn hụt.
class ListeningReviewList extends StatelessWidget {
  const ListeningReviewList({super.key, required this.session, required this.result, required this.audio});

  final ListeningSession session;
  final ListeningResult result;
  final ListeningAudio audio;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, question) in session.questions.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ReviewCard(
              number: index + 1,
              question: question,
              review: result.reviewOf(question.id),
              clip: session.clipAt(question.clip),
              line: session.lineAt(question.line),
              audio: audio,
            ),
          ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.number,
    required this.question,
    required this.review,
    required this.clip,
    required this.line,
    required this.audio,
  });

  final int number;
  final ListeningQuestion question;
  final ListeningReview? review;
  final ListeningClip? clip;
  final ListeningLine? line;
  final ListeningAudio audio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final review = this.review;
    final clip = this.clip;
    final correct = review?.correct ?? false;
    final choice = review?.choice;
    String? optionAt(int? index) =>
        index != null && index >= 0 && index < question.choices.length ? question.choices[index] : null;
    final answer = optionAt(review?.answer);
    final mine = optionAt(choice);
    final tone = colors.readable(correct ? colors.ok : colors.bad);
    final optionStyle = question.type.japanese
        ? AppTypography.japaneseBody(color: colors.textPrimary)
        : AppTypography.ui(size: AppTypography.body, color: colors.textPrimary, height: 1.45);

    return CozyPanel(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 14, AppSpacing.md, AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                label: correct ? 'Đúng' : (choice == null ? 'Bỏ trống' : 'Chưa đúng'),
                child: LineIcon(correct ? CozyIcon.check : CozyIcon.close, size: 18, strokeWidth: 3, color: tone),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Câu $number · ${question.type.label}',
                    style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
              ),
              if (clip != null)
                ListeningPlayButton(audio: audio, url: clip.playbackUrl, tooltip: 'Nghe lại đoạn ${clip.index + 1}'),
            ],
          ),
          if (question.text case final text?) ...[
            const SizedBox(height: AppSpacing.sm),
            ListeningRubyText(text, color: colors.textSecondary, size: 15),
          ],
          if (!correct)
            _Labeled(label: 'Bạn chọn', child: Text(mine ?? '(bỏ trống)', style: optionStyle.copyWith(color: colors.textSecondary))),
          if (answer != null) _Labeled(label: 'Đáp án', child: Text(answer, style: optionStyle)),
          if (line case final line?) ...[
            const SizedBox(height: AppSpacing.md),
            ListeningLineText(line: line),
          ],
        ],
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(label, size: 11),
          const SizedBox(height: 2),
          child,
        ],
      ),
    );
  }
}

/// Một câu thoại: người nói và câu có furigana.
class ListeningLineText extends StatelessWidget {
  const ListeningLineText({super.key, required this.line});

  final ListeningLine line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final speaker = line.speaker;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(color: colors.surfaceVariant, borderRadius: AppRadius.mdAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (speaker != null)
            Text(speaker,
                style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.textSecondary)),
          ListeningRubyText(line.ruby),
        ],
      ),
    );
  }
}

/// Lời thoại của cả bài: từng đoạn một nút nghe lại, rồi các câu của đoạn.
class ListeningTranscript extends StatelessWidget {
  const ListeningTranscript({super.key, required this.clips, required this.audio});

  final List<ListeningClip> clips;
  final ListeningAudio audio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final clip in clips)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: CozyPanel(
              radius: 18,
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ListeningPlayButton(audio: audio, url: clip.playbackUrl, tooltip: 'Nghe đoạn ${clip.index + 1}'),
                      const SizedBox(width: AppSpacing.sm),
                      Text('Đoạn ${clip.index + 1}',
                          style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final line in clip.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: ListeningLineText(line: line),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
