import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../exercise/widgets/question_card_faces.dart';
import '../../kanji/widgets/kanji_card_faces.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../models/srs_card.dart';
import '../models/srs_progress.dart';

/// Hai mặt của một thẻ ôn. Thẻ từ vựng: mặt trước chỉ có từ, mặt sau có cách
/// đọc, nghĩa, Hán-Việt và một câu ví dụ. Thẻ Kanji: xem [KanjiCardFront];
/// thẻ câu sai: xem [QuestionCardFront].
///
/// Người học tự nhớ đáp án **trước** khi lật — lật là một thao tác riêng, nên
/// thẻ không bao giờ mở sẵn mặt sau.
///
/// Cú lật là một vòng quay quanh trục dọc, không phải một lần mờ chéo: người
/// học thấy đây vẫn là **một** thẻ có hai mặt, thay vì hai nội dung thay nhau
/// ở cùng một chỗ. Nền giấy giữ nguyên ở cả hai mặt — chuyển động đã nói hết,
/// đổi thêm màu nền chỉ làm chữ phụ mất tương phản.
class SrsFlashcard extends StatelessWidget {
  const SrsFlashcard({super.key, required this.card, required this.revealed, this.onReveal});

  final SrsCard card;
  final bool revealed;
  final VoidCallback? onReveal;

  static const double _minHeight = 340;

  /// Độ sâu phối cảnh của cú lật: đủ để thấy thẻ có chiều, chưa tới mức méo chữ.
  static const double _perspective = 0.0012;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final item = card.item;
    final unavailable = card.unavailable || item == null;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return TweenAnimationBuilder<double>(
      // Không đặt `begin`: thẻ mới dựng ra đã ở đúng mặt của nó, chỉ khi
      // [revealed] đổi giữa hai lần dựng thì mới có vòng quay.
      tween: Tween(end: revealed ? 1 : 0),
      duration: reduceMotion ? Duration.zero : AppDurations.normal,
      curve: Curves.easeOutCubic,
      builder: (context, turn, _) {
        // Quá nửa vòng thì mặt sau mới hướng về người xem.
        final showBack = turn >= 0.5;
        final face = unavailable
            ? const _Unavailable()
            : showBack
                ? _back(item)
                : _front(item);

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, _perspective)
            ..rotateY(turn * math.pi),
          child: Transform(
            // Nửa sau của vòng quay làm nội dung thành ảnh gương; quay bù nửa
            // vòng nữa để chữ mặt sau đọc xuôi.
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateY(showBack ? math.pi : 0),
            child: Material(
              color: colors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: colors.border),
              ),
              child: InkWell(
                onTap: revealed || unavailable ? null : onReveal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _minHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!unavailable) _CardMeta(card: card),
                        const SizedBox(height: AppSpacing.sm),
                        face,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _front(SrsItem item) => switch (item) {
        SrsVocabularyItem(:final vocabulary) => _VocabularyFront(item: vocabulary),
        SrsKanjiItem(:final kanji) => KanjiCardFront(kanji: kanji),
        SrsQuestionItem(:final question, :final exerciseTitle) =>
          QuestionCardFront(question: question, exerciseTitle: exerciseTitle),
      };

  Widget _back(SrsItem item) => switch (item) {
        SrsVocabularyItem(:final vocabulary) => _VocabularyBack(item: vocabulary),
        SrsKanjiItem(:final kanji) => KanjiCardBack(kanji: kanji),
        SrsQuestionItem(:final question) => QuestionCardBack(question: question),
      };
}

/// Loại thẻ bên trái, hộp Leitner bên phải — chữ nhỏ ở mép trên thẻ.
///
/// Một dòng "Hộp 2 → 3 · 7 ngày" thay cho dải năm ngăn trước đây: người học cần
/// biết "nhớ thì thẻ đi đâu", không cần xem cả hộp ở mỗi thẻ.
class _CardMeta extends StatelessWidget {
  const _CardMeta({required this.card});

  final SrsCard card;

  @override
  Widget build(BuildContext context) {
    final style =
        AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: context.colors.textSecondary);
    final box = card.progress.box.clamp(1, SrsProgress.maxBox);
    final last = box >= SrsProgress.maxBox;
    final days = card.progress.daysIfRemembered;
    final type = switch (card.item) {
      SrsKanjiItem() => 'Chữ Hán',
      SrsQuestionItem() => 'Câu sai',
      SrsVocabularyItem() || null => 'Từ vựng',
    };
    return Semantics(
      label: last
          ? 'Thẻ ở hộp cuối, nhớ thì gặp lại sau $days ngày'
          : 'Thẻ ở hộp $box, nhớ thì lên hộp ${box + 1} và gặp lại sau $days ngày',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(type, style: style)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Text(
              last ? 'Hộp cuối · $days ngày' : 'Hộp $box → ${box + 1} · $days ngày',
              textAlign: TextAlign.end,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

class _VocabularyFront extends StatelessWidget {
  const _VocabularyFront({required this.item});

  final Vocabulary item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.xxl),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(item.word,
              textAlign: TextAlign.center,
              style: AppTypography.japaneseDisplay(size: 92, weight: FontWeight.w700, color: colors.textPrimary)
                  .copyWith(height: 1.2)),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Nhớ cách đọc và nghĩa rồi chạm để lật thẻ',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _VocabularyBack extends StatelessWidget {
  const _VocabularyBack({required this.item});

  final Vocabulary item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final example = item.examples.isEmpty ? null : item.examples.first;
    final reading = item.hiragana.isNotEmpty ? item.hiragana : item.word;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.hiragana.isNotEmpty && item.hiragana != item.word)
          Text(item.hiragana,
              textAlign: TextAlign.center,
              style: AppTypography.japaneseDisplay(size: 20, weight: FontWeight.w400, color: colors.textSecondary)
                  .copyWith(letterSpacing: 2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(item.word,
              textAlign: TextAlign.center,
              style: AppTypography.japaneseDisplay(size: 56, weight: FontWeight.w700, color: colors.textPrimary)
                  .copyWith(height: 1.22)),
        ),
        if (item.hanviet?.isNotEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.xs),
          Center(child: HanVietTag(item.hanviet!)),
        ],
        const SizedBox(height: 10),
        Text(item.meaning,
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.27)),
        const SizedBox(height: 10),
        Center(child: SpeakButton(text: reading, audioUrl: item.audioUrl, size: 48)),
        if (example != null) ...[
          const SizedBox(height: AppSpacing.lg),
          DashedRule(color: colors.border),
          const SizedBox(height: 14),
          Text(example.sentence,
              style: AppTypography.japaneseDisplay(size: 18, weight: FontWeight.w400, color: colors.textPrimary)
                  .copyWith(height: 1.55)),
          Text(example.meaning,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.43)),
        ],
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.link_off, size: 48, color: context.colors.textDisabled),
        AppGap.md,
        Text('Nội dung không còn tồn tại', style: textTheme.titleMedium),
        AppGap.xs,
        Text(
          'Nội dung này đã bị xoá khỏi kho. Bỏ qua thẻ hoặc xoá nó khỏi lịch ôn.',
          style: textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
