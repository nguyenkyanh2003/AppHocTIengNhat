import 'dart:math';

import 'kana.dart';
import 'kana_progress.dart';

/// Một câu luyện: nhìn chữ, chọn cách đọc.
class KanaQuestion {
  const KanaQuestion({required this.kana, required this.script, required this.choices, required this.answer});

  final Kana kana;
  final KanaScript script;

  /// Các cách đọc để chọn; [answer] là chỉ số của cách đọc đúng.
  final List<String> choices;
  final int answer;

  String get character => kana.of(script);
}

/// Số lựa chọn mỗi câu.
const int kanaChoices = 4;

/// Số chữ đã thuộc ở các hàng trước được trộn vào để ôn.
const int kanaReviewCount = 4;

/// Một lượt luyện hàng [row]: mỗi chữ của hàng hỏi hai lần — đủ để thuộc ngay
/// trong lượt nếu đọc đúng cả hai — cộng vài chữ đã thuộc để không quên hàng cũ.
///
/// Lựa chọn nhiễu lấy cùng phần bảng (âm cơ bản nhiễu bằng âm cơ bản), để "kya"
/// không lộ ra giữa "ka", "ki", "ku". Hàm thuần: test truyền [random] cố định.
List<KanaQuestion> buildKanaQuiz({
  required KanaRow row,
  required KanaScript script,
  required KanaProgress progress,
  required Random random,
}) {
  final rowKana = row.kana.toList();
  final review = (allKana
          .where((kana) => !rowKana.contains(kana) && progress.isLearned(kana.of(script)))
          .toList()
        ..shuffle(random))
      .take(kanaReviewCount);
  final asked = [...rowKana, ...rowKana, ...review]..shuffle(random);

  return [
    for (final kana in asked) _question(kana, script, random),
  ];
}

KanaQuestion _question(Kana kana, KanaScript script, Random random) {
  final section = kanaChart.firstWhere((section) => section.kana.contains(kana));
  final pool = {for (final other in section.kana) other.romaji}..remove(kana.romaji);
  final wrong = (pool.toList()..shuffle(random)).take(kanaChoices - 1);
  final choices = [kana.romaji, ...wrong]..shuffle(random);
  return KanaQuestion(kana: kana, script: script, choices: choices, answer: choices.indexOf(kana.romaji));
}
