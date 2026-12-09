import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/listening.dart';
import '../models/listening_topics.dart';

/// Trước khi nghe: tình huống là gì, cách luyện, và chữ Hán sẽ nghe thấy —
/// như phần "chuẩn bị" của các app luyện nghe, để người mới không bị ngợp.
class ListeningPrepareView extends StatelessWidget {
  const ListeningPrepareView({super.key, required this.session});

  final ListeningSession session;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final track = session.track;
    final book = listeningBook(track.book);
    final best = track.bestScore;
    final types = {for (final question in session.questions) question.type.label};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            SoftPill('${book.nameVi} · ${book.level}'),
            SoftPill(track.topicVi, outlined: true),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(track.titleVi,
              style: AppTypography.ui(size: 26, weight: FontWeight.w800, color: colors.textPrimary, height: 1.25)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(track.titleJa, style: AppTypography.japaneseBody(color: colors.textSecondary)),
        const SizedBox(height: AppSpacing.xs),
        Text('Bài ${track.lesson} · ${track.lessonTitleVi}',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        const SizedBox(height: AppSpacing.lg),
        CozyPanel(
          radius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel('Cách luyện · ${session.clips.length} đoạn · ${session.questions.length} câu hỏi'),
              const SizedBox(height: 10),
              for (final (index, step) in _steps.indexed) _Step(number: index + 1, text: step),
              Text('Lượt này có: ${types.join(', ')}.',
                  style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.4)),
              if (best != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Điểm cao nhất của bạn: $best/100. Mỗi lượt là một bộ câu hỏi mới.',
                    style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.4)),
              ],
            ],
          ),
        ),
        if (session.keywords.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Chữ Hán sẽ nghe thấy'),
          const SizedBox(height: 10),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [for (final keyword in session.keywords) _Keyword(keyword: keyword)],
          ),
        ],
      ],
    );
  }

  static const _steps = [
    'Mỗi câu hỏi gắn với một đoạn: nghe bao nhiêu lần cũng được, bấm 1× để nghe chậm.',
    'Chưa nhìn lời thoại: cố bắt con số, tên người, từ khoá.',
    'Nộp bài để xem đáp án, đọc lời thoại có furigana và nghe lại từng đoạn.',
  ];
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: colors.tint, shape: BoxShape.circle),
            child: Text('$number',
                style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.primaryStrong)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

/// Một chữ Hán kèm cách đọc, như thẻ nhỏ.
class _Keyword extends StatelessWidget {
  const _Keyword({required this.keyword});

  final ListeningKeyword keyword;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(keyword.reading, style: AppTypography.japaneseReading(color: colors.textSecondary)),
          Text(keyword.word,
              style: AppTypography.japaneseDisplay(size: AppTypography.subtitle, weight: FontWeight.w700, color: colors.textPrimary)),
        ],
      ),
    );
  }
}
