import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/flashcards/providers/flashcard_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/add_kanji_to_deck.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/kanji_list_card.dart';

const _gaku = Kanji(
  id: 'k1',
  character: '学',
  hanviet: 'Học',
  meaning: 'học tập',
  level: 'N5',
  onyomi: ['ガク'],
  kunyomi: ['まな.ぶ'],
  examples: [KanjiExample(word: '学生', hiragana: 'がくせい', meaning: 'học sinh')],
);

/// Mở danh sách có chữ 学 với server giả; trả về các yêu cầu ghi đã gửi.
Future<List<(String, Map<String, dynamic>)>> _pump(WidgetTester tester, Future<void> Function() body) async {
  tester.view.physicalSize = const Size(360, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final writes = <(String, Map<String, dynamic>)>[];
  final client = MockClient((request) async {
    final path = request.url.path.replaceFirst('/api/flashcard/decks', '');
    if (request.method == 'POST') writes.add((path, jsonDecode(request.body) as Map<String, dynamic>));
    final Object data = path == '/outline'
        ? [{'_id': 'bai28', 'title': 'Bài 28', 'parent': null, 'total_cards': 0}]
        : {'_id': 'moi', 'title': 'Bộ', 'cards': [], 'path': [], 'children': []};
    return http.Response.bytes(utf8.encode(jsonEncode({'data': data})), 200,
        headers: const {'content-type': 'application/json; charset=utf-8'});
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => FlashcardProvider(),
      child: MaterialApp(theme: AppTheme.lightTheme, home: const Scaffold(body: KanjiListCard(kanji: _gaku))),
    ));
    await tester.tap(find.byTooltip('Thêm vào bộ thẻ của tôi'));
    await tester.pumpAndSettle();
    await body();
  }, () => client);
  return writes;
}

void main() {
  group('thẻ của một chữ Kanji', () {
    test('mặt trước chỉ có chữ; mặt sau có âm Hán Việt, nghĩa, cách đọc và từ ví dụ', () {
      final card = kanjiFlashcard(_gaku);

      expect(card.front, '学');
      expect(card.frontSubtext, isNull, reason: 'để cách đọc ở mặt trước thì lộ đáp án');
      expect(card.back, 'HỌC · học tập');
      expect(card.backSubtext, 'Âm On: ガク\nÂm Kun: まな.ぶ\n学生（がくせい）: học sinh');
    });

    test('nghĩa trùng âm Hán Việt không ghi hai lần; chữ thiếu dữ liệu vẫn thành thẻ hợp lệ', () {
      expect(kanjiFlashcard(const Kanji(id: 'k', character: '仏', hanviet: 'Phật', meaning: 'phật')).back, 'PHẬT');

      final bare = kanjiFlashcard(const Kanji(id: 'k', character: '々'));
      expect(bare.back, isNotEmpty);
      expect(bare.backSubtext, isNull);
    });

    test('không vượt giới hạn của server dù chữ có nghĩa và cách đọc rất dài', () {
      final card = kanjiFlashcard(Kanji(
        id: 'k',
        character: '生',
        meaning: 'sinh ' * 80,
        kunyomi: [for (var i = 0; i < 12; i++) 'い.きる' * 30],
      ));

      expect(card.back.length, lessThanOrEqualTo(200));
      expect(card.backSubtext!.length, lessThanOrEqualTo(300));
    });
  });

  testWidgets('từ danh sách Kanji thêm thẳng vào bộ có sẵn', (tester) async {
    final writes = await _pump(tester, () async {
      await tester.tap(find.text('Bài 28'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
    });

    expect(writes.single.$1, '/bai28/cards');
    expect(writes.single.$2['front'], '学');
    expect(find.text('Đã thêm vào bộ flashcard!'), findsOneWidget);
  });

  testWidgets('tạo bộ mới tại chỗ: bộ thuộc loại Kanji, bàn phím mở không che nút tạo', (tester) async {
    final writes = await _pump(tester, () async {
      await tester.tap(find.text('Tạo bộ mới'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kanji bài 28');
      await tester.ensureVisible(find.text('Tạo và thêm thẻ'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Tạo và thêm thẻ')).bottom, lessThan(720 - 300));
      await tester.tap(find.text('Tạo và thêm thẻ'));
      await tester.pumpAndSettle();
    });

    expect(writes.first.$2, containsPair('category', 'kanji'));
    expect(writes.last.$1, '/moi/cards');
  });
}
