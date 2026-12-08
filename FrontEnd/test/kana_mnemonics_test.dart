import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/kana/models/kana.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana_mnemonics.dart';

void main() {
  test('mọi ô của bảng, cả hai loại chữ, đều có mẹo nhớ', () {
    for (final section in kanaChart) {
      for (final kana in section.kana) {
        for (final script in KanaScript.values) {
          expect(kanaMnemonic(kana.of(script)), isNotNull, reason: kana.of(script));
        }
      }
    }
  });

  test('âm đục, bán đục và âm ghép chỉ về chữ gốc đúng loại chữ', () {
    expect(kanaMnemonic('が'), contains('か'));
    expect(kanaMnemonic('ぢ'), contains('ち'));
    expect(kanaMnemonic('ば'), contains('は'));
    expect(kanaMnemonic('ぱ'), allOf(contains('は'), contains('p')));
    expect(kanaMnemonic('ゾ'), contains('ソ'));
    expect(kanaMnemonic('ピ'), contains('ヒ'));
    expect(kanaMnemonic('きゃ'), allOf(contains('き'), contains('ゃ')));
    expect(kanaMnemonic('a'), isNull);
  });

  test('cặp dễ nhầm nhắc nhau', () {
    expect(kanaMnemonic('シ'), contains('ツ'));
    expect(kanaMnemonic('ツ'), contains('シ'));
    expect(kanaMnemonic('ソ'), contains('ン'));
    expect(kanaMnemonic('ン'), contains('ソ'));
  });
}
