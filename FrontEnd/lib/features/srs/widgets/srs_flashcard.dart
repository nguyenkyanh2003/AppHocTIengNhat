import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../kanji/widgets/kanji_card_faces.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../models/srs_card.dart';

/// Hai mặt của một thẻ ôn. Thẻ từ vựng: mặt trước chỉ có từ, mặt sau có cách
/// đọc, nghĩa, Hán-Việt và một câu ví dụ. Thẻ Kanji: xem [KanjiCardFront].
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

  static const double _minHeight = 280;

  /// Độ sâu phối cảnh của cú lật: đủ để thấy thẻ có chiều, chưa tới mức méo chữ.
  static const double _perspective = 0.0012;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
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
              color: calm.card,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.xlAll,
                side: BorderSide(color: calm.cardBorder),
              ),
              child: InkWell(
                onTap: revealed || unavailable ? null : onReveal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _minHeight),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: face,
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
      };

  Widget _back(SrsItem item) => switch (item) {
        SrsVocabularyItem(:final vocabulary) => _VocabularyBack(item: vocabulary),
        SrsKanjiItem(:final kanji) => KanjiCardBack(kanji: kanji),
      };
}

class _VocabularyFront extends StatelessWidget {
  const _VocabularyFront({required this.item});

  final Vocabulary item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.level != null) LevelBadge(item.level!),
        AppGap.lg,
        Text(item.word, style: theme.textTheme.displayMedium, textAlign: TextAlign.center),
        AppGap.xl,
        Text(
          'Nhớ cách đọc và nghĩa rồi chạm để lật thẻ',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _VocabularyBack extends StatelessWidget {
  const _VocabularyBack({required this.item});

  final Vocabulary item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final example = item.examples.isEmpty ? null : item.examples.first;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(item.word, style: textTheme.headlineMedium, textAlign: TextAlign.center),
        AppGap.xs,
        Text(item.hiragana, style: textTheme.titleMedium?.copyWith(color: context.colors.primary)),
        if (item.hanviet?.isNotEmpty ?? false) ...[
          AppGap.xs,
          Text(item.hanviet!.toUpperCase(), style: textTheme.labelLarge),
        ],
        AppGap.lg,
        Text(item.meaning, style: textTheme.titleLarge, textAlign: TextAlign.center),
        if (example != null) ...[
          AppGap.lg,
          const Divider(),
          AppGap.sm,
          Text(example.sentence, style: textTheme.bodyLarge, textAlign: TextAlign.center),
          Text(example.meaning, style: textTheme.bodySmall, textAlign: TextAlign.center),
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
