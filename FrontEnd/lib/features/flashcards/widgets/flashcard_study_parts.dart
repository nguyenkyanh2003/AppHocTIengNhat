import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../models/flashcard_deck.dart';

/// Hai mặt của một thẻ đang học, dù thẻ đến từ bộ thẻ tự tạo hay từ vựng.
typedef FlashcardFace = ({String front, String? frontSubtext, String back, String? backSubtext});

FlashcardFace faceOfCard(FlashcardCard card) =>
    (front: card.front, frontSubtext: card.frontSubtext, back: card.back, backSubtext: card.backSubtext);

/// Mặt sau của thẻ từ vựng có câu ví dụ đầu tiên nếu từ có.
FlashcardFace faceOfVocabulary(Vocabulary word) => (
      front: word.word,
      frontSubtext: word.hiragana,
      back: word.meaning,
      backSubtext: word.examples.isNotEmpty ? word.examples.first.sentence : null,
    );

/// Tiến độ phiên dưới thanh trên: mỗi thẻ một đoạn (đoạn sage là thẻ đã nhớ,
/// đoạn cát là thẻ đang học); bộ quá dài thì thành một thanh liền.
class FlashcardStudyProgress extends StatelessWidget {
  const FlashcardStudyProgress({super.key, required this.known, required this.total});

  final int known;
  final int total;

  static const int maxSegments = 30;

  @override
  Widget build(BuildContext context) {
    final label = 'Đã nhớ $known trên $total thẻ';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, 0),
      child: total <= maxSegments
          ? SegmentBar(
              total: total,
              done: known,
              current: known < total ? known : null,
              height: 6,
              semanticLabel: label,
            )
          : SoftProgressBar(value: total == 0 ? 0 : known / total, height: 6, semanticLabel: label),
    );
  }
}

/// Không có thẻ nào để học.
class FlashcardStudyEmpty extends StatelessWidget {
  const FlashcardStudyEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      title: 'Không có từ vựng để học',
      message: 'Chọn một bộ khác, hoặc thêm thẻ vào bộ này trước.',
      action: CozyOutlineButton(label: 'Quay lại', height: 48, onPressed: () => Navigator.pop(context)),
    );
  }
}
