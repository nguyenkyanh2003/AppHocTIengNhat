import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/flashcards/models/flashcard_session.dart';

void main() {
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
