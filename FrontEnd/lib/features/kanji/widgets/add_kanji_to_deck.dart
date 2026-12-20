import 'package:flutter/material.dart';

import '../../flashcards/models/flashcard_deck.dart';
import '../../flashcards/widgets/add_to_flashcard_dialog.dart';
import '../models/kanji.dart';

/// Thẻ của một chữ Kanji. Mặt trước chỉ có chữ, như thẻ ôn Kanji: để cách đọc ở
/// đó thì lộ đáp án. Mặt sau là âm Hán Việt và nghĩa, dưới là cách đọc và một từ ví dụ.
FlashcardCardDraft kanjiFlashcard(Kanji kanji) {
  final hanviet = kanji.hanviet?.trim() ?? '';
  final meaning = kanji.displayMeaning?.trim() ?? '';
  final example = kanji.examples.firstOrNull;
  final details = [
    if (kanji.onyomi.isNotEmpty) 'Âm On: ${kanji.onyomi.take(_maxReadings).join('、')}',
    if (kanji.kunyomi.isNotEmpty) 'Âm Kun: ${kanji.kunyomi.take(_maxReadings).join('、')}',
    if (example != null) '${example.word}（${example.hiragana}）: ${example.meaning}',
  ].join('\n');
  final back = [
    if (hanviet.isNotEmpty) hanviet.toUpperCase(),
    if (meaning.isNotEmpty && meaning.toLowerCase() != hanviet.toLowerCase()) meaning,
  ].join(' · ');

  return FlashcardCardDraft(
    front: kanji.character,
    // Server bắt buộc mặt sau có chữ; chữ chưa có cả nghĩa lẫn âm Hán Việt thì ghi rõ.
    back: back.isEmpty ? 'Chưa có nghĩa' : _clip(back, 200),
    backSubtext: details.isEmpty ? null : _clip(details, 300),
  );
}

/// Chữ như 生 có hơn mười cách đọc, chép hết thì mặt sau thành một khối chữ.
const _maxReadings = 4;

/// Server nhận tối đa [max] ký tự.
String _clip(String text, int max) => text.length <= max ? text : '${text.substring(0, max - 1)}…';

/// Mở bảng chọn bộ thẻ để thêm [kanji] vào.
Future<bool?> showAddKanjiToDeck(BuildContext context, Kanji kanji) {
  final card = kanjiFlashcard(kanji);
  return AddToFlashcardDialog.show(
    context,
    front: card.front,
    back: card.back,
    backSubtext: card.backSubtext,
    category: 'kanji',
  );
}
