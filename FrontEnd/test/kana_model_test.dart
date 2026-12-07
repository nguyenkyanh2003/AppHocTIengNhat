import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/kana/models/kana.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana_progress.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana_quiz.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_strokes.dart';

void main() {
  test('bảng đủ 46 âm cơ bản, 25 âm đục, 33 âm ghép, không âm nào lặp', () {
    expect([for (final section in kanaChart) section.kana.length], [46, 25, 33]);
    expect(allKana.map((kana) => kana.hiragana).toSet(), hasLength(104));
    expect(kanaChart.first.rows[7].cells.map((cell) => cell?.romaji), ['ya', null, 'yu', null, 'yo']);
  });

  test('katakana suy ra từ hiragana, kể cả âm ghép', () {
    String kata(String hiragana) => allKana.firstWhere((kana) => kana.hiragana == hiragana).katakana;
    expect([kata('あ'), kata('を'), kata('ん'), kata('ぢ'), kata('きゃ'), kata('ぴょ')], ['ア', 'ヲ', 'ン', 'ヂ', 'キャ', 'ピョ']);
    expect(allKana.firstWhere((kana) => kana.hiragana == 'しゃ').romaji, 'sha');
  });

  test('mọi chữ đơn trong bảng đều có nét mẫu KanjiVG đọc được, ở cả hai loại chữ', () {
    final document = jsonDecode(File('assets/kana/kana_strokes.json').readAsStringSync()) as Map<String, dynamic>;
    final strokes = Map<String, dynamic>.from(document['strokes'] as Map);
    expect(document['source'], contains('CC BY-SA 3.0'));

    for (final kana in allKana.where((kana) => kana.hiragana.length == 1)) {
      for (final script in KanaScript.values) {
        final character = kana.of(script);
        expect(KanjiStrokes.parse(strokes[character] as String?), isNotNull, reason: 'thiếu nét của $character');
      }
    }
    expect(KanjiStrokes.parse(strokes['あ'] as String)!.count, 3);
    expect(KanjiStrokes.parse(strokes['ン'] as String)!.count, 2);
  });

  test('thuộc khi đọc đúng hai lần liền; sai thì đếm lại; hiragana và katakana tính riêng', () {
    var progress = const KanaProgress();
    progress = progress.record('あ', correct: true);
    expect(progress.isLearned('あ'), isFalse);
    progress = progress.record('あ', correct: true);
    expect(progress.isLearned('あ'), isTrue);
    expect(progress.isLearned('ア'), isFalse);

    progress = progress.record('あ', correct: false);
    expect(progress.isLearned('あ'), isFalse);
    expect(KanaProgress.fromJson(jsonDecode(jsonEncode(progress.toJson()))).streaks, progress.streaks);
    expect(KanaProgress.fromJson('hỏng').streaks, isEmpty);
  });

  test('hàng nên luyện là hàng đầu tiên còn chữ chưa thuộc', () {
    var progress = const KanaProgress();
    expect(progress.nextRow(KanaScript.hiragana)?.labelOf(KanaScript.hiragana), 'あ');
    for (final character in 'あいうえお'.split('')) {
      progress = progress.record(character, correct: true).record(character, correct: true);
    }
    expect(progress.nextRow(KanaScript.hiragana)?.labelOf(KanaScript.hiragana), 'か');
    expect(progress.nextRow(KanaScript.katakana)?.labelOf(KanaScript.katakana), 'ア');
  });

  test('lượt luyện: mỗi chữ của hàng hai lần, vài chữ đã thuộc để ôn, bốn lựa chọn cùng phần bảng', () {
    var progress = const KanaProgress();
    for (final character in 'あいうえおかきくけこ'.split('')) {
      progress = progress.record(character, correct: true).record(character, correct: true);
    }
    final row = kanaRows[2];
    final quiz = buildKanaQuiz(row: row, script: KanaScript.hiragana, progress: progress, random: Random(7));

    expect(quiz, hasLength(5 * 2 + kanaReviewCount));
    for (final kana in row.kana) {
      expect(quiz.where((question) => question.kana == kana), hasLength(2));
    }
    final review = quiz.where((question) => !row.kana.contains(question.kana));
    expect(review.every((question) => progress.isLearned(question.character)), isTrue);

    final basic = kanaChart.first.kana.map((kana) => kana.romaji).toSet();
    for (final question in quiz) {
      expect(question.choices.toSet(), hasLength(kanaChoices));
      expect(question.choices[question.answer], question.kana.romaji);
      expect(basic.containsAll(question.choices), isTrue, reason: 'nhiễu cùng phần âm cơ bản');
    }
  });

  test('chưa thuộc chữ nào thì lượt chỉ gồm hàng đang luyện', () {
    final quiz = buildKanaQuiz(
      row: kanaRows.first,
      script: KanaScript.katakana,
      progress: const KanaProgress(),
      random: Random(1),
    );
    expect(quiz, hasLength(10));
    expect(quiz.first.character, isIn(['ア', 'イ', 'ウ', 'エ', 'オ']));
  });
}
