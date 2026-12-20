import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/flashcards/models/flashcard_deck.dart';
import 'package:apphoctiengnnhat/features/flashcards/models/flashcard_deck_outline.dart';
import 'package:apphoctiengnnhat/features/flashcards/providers/flashcard_provider.dart';
import 'package:apphoctiengnnhat/features/flashcards/screens/create_flashcard_deck_screen.dart';
import 'package:apphoctiengnnhat/features/flashcards/screens/flashcard_deck_detail_screen.dart';
import 'package:apphoctiengnnhat/features/flashcards/widgets/add_to_flashcard_dialog.dart';
import 'package:apphoctiengnnhat/features/flashcards/widgets/flashcard_form_parts.dart';

FlashcardDeck _node(String id, [String? parent]) => FlashcardDeck(id: id, title: id, parentId: parent);

/// bai28 › { nghe, tuvung › dongtu }, và khac.
final _decks = [_node('bai28'), _node('nghe', 'bai28'), _node('tuvung', 'bai28'), _node('dongtu', 'tuvung'), _node('khac')];

List<String> _targets(String id) => [
      for (final node in moveTargets(_decks.firstWhere((deck) => deck.id == id), _decks)) node.deck.id,
    ];

/// Server giả nhớ vừa đủ: "Bài 28" chứa "Phần nghe"; "Bài 29" đứng riêng.
class _Server {
  final requests = <String>[];
  final bodies = <Map<String, dynamic>>[];
  int listeningCards = 6;
  bool listeningMoved = false;

  Map<String, dynamic> get _listening => {
        '_id': 'nghe', 'title': 'Phần nghe', 'parent': listeningMoved ? null : 'bai28', 'cards': [],
        'total_cards': listeningCards, 'tree_cards': listeningCards, 'deck_count': 0,
      };

  http.Client get client => MockClient((request) async {
        final path = request.url.path.replaceFirst('/api/flashcard/decks', '');
        requests.add('${request.method} $path');
        if (request.method == 'PUT') {
          bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
          listeningMoved = bodies.last['parent'] == null;
        }
        final Object data = switch (path) {
          '/outline' => [
              {'_id': 'bai28', 'title': 'Bài 28', 'parent': null, 'total_cards': 0},
              _listening,
              {'_id': 'bai29', 'title': 'Bài 29', 'parent': null, 'total_cards': 2},
            ],
          '/bai28' => {
              '_id': 'bai28', 'title': 'Bài 28', 'cards': [], 'path': [], 'category': 'grammar', 'level': 'N4',
              'deck_count': listeningMoved ? 0 : 1, 'tree_cards': listeningMoved ? 0 : listeningCards,
              'children': [if (!listeningMoved) _listening],
            },
          '/bai28/study' => {
              '_id': 'bai28', 'title': 'Bài 28',
              'cards': [{'_id': 'c1', 'front': '駅', 'back': 'nhà ga'}],
            },
          _ => {..._listening, 'path': [if (!listeningMoved) {'_id': 'bai28', 'title': 'Bài 28'}], 'children': []},
        };
        return http.Response.bytes(utf8.encode(jsonEncode({'data': data})), 200,
            headers: const {'content-type': 'application/json; charset=utf-8'});
      });
}

Future<GoRouter> _pump(WidgetTester tester, {String location = '/flashcards/bai28', Size size = const Size(400, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: location, routes: [
    GoRoute(path: '/flashcards', builder: (_, __) => const Scaffold(body: Text('Danh sách')), routes: [
      GoRoute(
          path: 'new',
          builder: (_, state) => CreateFlashcardDeckScreen(parentId: state.uri.queryParameters['parent'])),
      GoRoute(
        path: ':id',
        builder: (_, state) => FlashcardDeckDetailScreen(deckId: state.pathParameters['id']!),
        routes: [
          GoRoute(
              path: 'study',
              builder: (_, state) => Scaffold(body: Text('Học ${(state.extra! as FlashcardDeck).cards.length} thẻ'))),
        ],
      ),
    ]),
    GoRoute(
      path: '/luu',
      builder: (context, _) => Scaffold(
        body: TextButton(
          onPressed: () => AddToFlashcardDialog.show(context, front: '駅', back: 'nhà ga'),
          child: const Text('Lưu từ'),
        ),
      ),
    ),
  ]);
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => FlashcardProvider(),
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test('xếp cây: con đứng ngay sau bộ chứa nó, bộ mồ côi ra ngoài cùng', () {
    final nodes = arrangeDecks([..._decks, _node('mocoi', 'da-xoa')]);
    expect(nodes.map((node) => node.deck.id), ['bai28', 'nghe', 'tuvung', 'dongtu', 'khac', 'mocoi']);
    expect(nodes[3].path, ['bai28', 'tuvung']);
  });

  test('nơi chuyển tới: không phải chính nó, con của nó, bộ đang chứa nó hay chỗ quá ba tầng', () {
    expect(_targets('khac'), ['bai28', 'nghe', 'tuvung']);
    expect(_targets('tuvung'), ['khac'], reason: 'mang theo một tầng con nên không vào được "nghe"');
    expect(_targets('dongtu'), ['bai28', 'nghe', 'khac']);
    expect(_targets('bai28'), isEmpty);
  });

  testWidgets('bộ lớn hiện bộ con và tổng thẻ; "Học cả bộ" lấy thẻ của mọi bộ con', (tester) async {
    final server = _Server();
    await http.runWithClient(() async {
      await _pump(tester);
      expect(find.text('Phần nghe'), findsOneWidget);
      expect(find.text('1 bộ con'), findsOneWidget);
      expect(find.text('Chưa có thẻ nào'), findsNothing);

      await tester.tap(find.text('Học cả bộ'));
      await tester.pumpAndSettle();
      expect(find.text('Học 1 thẻ'), findsOneWidget);
    }, () => server.client);
    expect(server.requests, containsAll(['GET /bai28/study', 'POST /bai28/study']));
  });

  testWidgets('vào bộ con rồi quay lại: bộ lớn còn đó và cập nhật số thẻ mới', (tester) async {
    final server = _Server();
    await http.runWithClient(() async {
      await _pump(tester);
      await tester.tap(find.text('Phần nghe'));
      await tester.pumpAndSettle();
      expect(find.text('Bài 28'), findsOneWidget, reason: 'đường dẫn cho biết đang nằm trong bộ nào');

      server.listeningCards = 9;
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Học cả bộ'), findsOneWidget);
      expect(find.textContaining('9 thẻ'), findsWidgets);
    }, () => server.client);
  });

  testWidgets('mở thẳng bộ con rồi bấm đường dẫn: bộ lớn tải và hiện ra', (tester) async {
    await http.runWithClient(() async {
      await _pump(tester, location: '/flashcards/nghe');
      await tester.tap(find.text('Bài 28'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Học cả bộ'), findsOneWidget);
    }, () => _Server().client);
  });

  testWidgets('tạo bộ con lấy sẵn danh mục, cấp độ của bộ lớn và gửi kèm bộ cha', (tester) async {
    final server = _Server();
    Map<String, dynamic>? created;
    await http.runWithClient(() async {
      await _pump(tester, size: const Size(400, 1400));
      await tester.tap(find.text('Thêm bộ con'));
      await tester.pumpAndSettle();
      expect(find.textContaining('nằm trong "Bài 28"'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Ngữ pháp');
      await tester.tap(find.byType(FlashcardSubmitButton));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
      if (request.method == 'POST') created = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response.fromStream(await server.client.send(http.Request(request.method, request.url)
        ..bodyBytes = request.bodyBytes));
    }));
    expect(created, containsPair('parent', 'bai28'));
    expect(created, containsPair('category', 'grammar'));
    expect(created, containsPair('level', 'N4'));
  });

  testWidgets('chuyển bộ ra ngoài cùng hoặc sang bộ khác, danh sách chọn không có bộ đang chứa nó', (tester) async {
    final server = _Server();
    await http.runWithClient(() async {
      await _pump(tester, location: '/flashcards/nghe');
      await tester.tap(find.byTooltip('Thao tác khác'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chuyển vào bộ khác'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Bài 29'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Bài 28'), findsNothing);

      await tester.tap(find.text('Ngoài cùng'));
      await tester.pumpAndSettle();
      expect(find.text('Đã đưa ra ngoài cùng'), findsOneWidget);
    }, () => server.client);
    expect(server.bodies, [{'parent': null}]);
  });

  testWidgets('xoá bộ lớn nói rõ số bộ con và số thẻ sẽ mất', (tester) async {
    await http.runWithClient(() async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Thao tác khác'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá bộ thẻ'));
      await tester.pumpAndSettle();
      expect(find.textContaining('xoá luôn 1 bộ con, tổng cộng 6 thẻ'), findsOneWidget);
    }, () => _Server().client);
  });

  testWidgets('lưu từ vựng chọn được thẳng bộ con, kèm tên bộ chứa nó', (tester) async {
    await http.runWithClient(() async {
      await _pump(tester, location: '/luu');
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      expect(find.text('Bài 28 · 6 thẻ'), findsOneWidget);
    }, () => _Server().client);
  });

  testWidgets('bộ lồng nhau không tràn ở bề rộng 320 khi chữ phóng to gấp đôi', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await http.runWithClient(() async {
      for (final location in ['/flashcards/bai28', '/flashcards/nghe']) {
        await _pump(tester, location: location, size: const Size(320, 700));
        expect(tester.takeException(), isNull, reason: location);
      }
    }, () => _Server().client);
  });
}
