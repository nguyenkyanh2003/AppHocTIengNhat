import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/flashcards/models/flashcard_session.dart';
import 'package:apphoctiengnnhat/features/flashcards/screens/flashcard_study_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';

void main() {
  testWidgets('phím cách và Enter lật được cả thẻ học lại sau khi chấm bằng phím mũi tên', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: FlashcardStudyScreen(vocabularies: [
        Vocabulary.fromJson({'_id': 'v1', 'word': '猫', 'hiragana': 'ねこ', 'meaning': 'con mèo'}),
      ]),
    ));
    await tester.pumpAndSettle();
    expect(find.text('猫'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('con mèo'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('猫'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('con mèo'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành!'), findsOneWidget);
  });

  test('"Đã nhớ" xong thẻ, "Chưa nhớ" đưa thẻ xuống cuối để gặp lại', () {
    final session = FlashcardSession(['a', 'b', 'c'], random: math.Random(1));
    final first = session.current;

    session.markAgain();
    expect(session.current, isNot(first));
    expect(session.againCount, 1);
    expect(session.known, 0);

    session.markKnown();
    session.markKnown();
    expect(session.current, first, reason: 'thẻ chưa nhớ quay lại cuối phiên');
    expect(session.position, 3);

    session.markKnown();
    expect(session.isFinished, isTrue);
    expect(session.current, isNull);
    expect(session.progress, 1);
  });

  test('học lại thì đếm lại từ đầu với đủ thẻ', () {
    final session = FlashcardSession([1, 2], random: math.Random(2))
      ..markKnown()
      ..markAgain();
    session.restart();
    expect(session.known, 0);
    expect(session.againCount, 0);
    expect(session.isFinished, isFalse);
    expect(session.position, 1);
  });

  test('phiên rỗng không lỗi', () {
    final session = FlashcardSession<int>([]);
    expect(session.isFinished, isTrue);
    expect(session.progress, 0);
    session.markKnown();
    session.markAgain();
  });
}
