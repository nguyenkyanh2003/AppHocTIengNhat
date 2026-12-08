import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_marks.dart';
import '../../../../shared/widgets/pronounce.dart';
import '../../../vocabulary/models/vocabulary.dart';
import 'study_card_deck.dart';

/// Học từ vựng bằng thẻ lật, mỗi lần một từ (xem [StudyCardDeck]).
///
/// Mặt trước chỉ có chữ để người học tự nhớ cách đọc và nghĩa; chạm để lật.
class StudyVocabularyStep extends StatelessWidget {
  const StudyVocabularyStep({
    super.key,
    required this.words,
    required this.isLearned,
    required this.isSaving,
    required this.onMarkLearned,
    required this.onUnmarkLearned,
  });

  final List<Vocabulary> words;
  final bool Function(Vocabulary word) isLearned;
  final bool Function(Vocabulary word) isSaving;
  final Future<void> Function(Vocabulary word) onMarkLearned;
  final Future<void> Function(Vocabulary word) onUnmarkLearned;

  Future<void> _speak(BuildContext context, Vocabulary word) => pronounce(
        context,
        audioUrl: word.audioUrl,
        text: word.hiragana.isNotEmpty ? word.hiragana : word.word,
        hint: 'Thẻ vẫn học được bằng mắt.',
      );

  @override
  Widget build(BuildContext context) {
    return StudyCardDeck<Vocabulary>(
      items: words,
      unit: 'Từ',
      labelOf: (word) => word.word,
      isLearned: isLearned,
      isSaving: isSaving,
      onMarkLearned: onMarkLearned,
      onUnmarkLearned: onUnmarkLearned,
      front: (word) => _Front(word: word),
      back: (word) => _Back(word: word),
      onSpeak: (word) => _speak(context, word),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({required this.word});

  final Vocabulary word;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.xxl),
        _Headword(word.word),
        const SizedBox(height: AppSpacing.lg),
        Text('Chạm để xem cách đọc và nghĩa',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: 13, weight: FontWeight.w600, color: colors.textSecondary)),
      ],
    );
  }
}

/// Mặt chữ lớn; từ dài thì thu nhỏ lại cho vừa thẻ thay vì xuống dòng giữa chữ.
class _Headword extends StatelessWidget {
  const _Headword(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseDisplay(size: 72, weight: FontWeight.w700, color: context.colors.textPrimary)
                .copyWith(height: 1.22)),
      );
}

class _Back extends StatelessWidget {
  const _Back({required this.word});

  final Vocabulary word;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final example = word.examples.isEmpty ? null : word.examples.first;
    final hanviet = word.hanviet?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (word.hiragana.isNotEmpty && word.hiragana != word.word)
          Text(word.hiragana,
              textAlign: TextAlign.center,
              style: AppTypography.japaneseDisplay(size: 20, weight: FontWeight.w400, color: colors.textSecondary)
                  .copyWith(letterSpacing: 2)),
        _Headword(word.word),
        if (hanviet.isNotEmpty) ...[
          const SizedBox(height: 6),
          Center(child: HanVietTag(hanviet)),
        ],
        const SizedBox(height: 10),
        Text(word.meaning,
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.27)),
        if (example != null) ...[
          const SizedBox(height: 22),
          DashedRule(color: colors.border),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Ví dụ'),
          const SizedBox(height: 6),
          Text(example.sentence,
              style: AppTypography.japaneseDisplay(size: 19, weight: FontWeight.w400, color: colors.textPrimary)
                  .copyWith(height: 1.58)),
          Text(example.meaning,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.43)),
        ],
      ],
    );
  }
}
