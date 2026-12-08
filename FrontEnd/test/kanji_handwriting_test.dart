import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_handwriting.dart';
import 'package:apphoctiengnnhat/features/kanji/providers/kanji_handwriting_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_handwriting_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/kanji_handwriting_pad.dart';

/// Nét mẫu dạng KanjiVG (khung 109) cho vài chữ đơn giản.
const _shapes = {
  '一': [
    [Offset(15, 55), Offset(95, 55)],
  ],
  '二': [
    [Offset(25, 35), Offset(85, 35)],
    [Offset(15, 80), Offset(95, 80)],
  ],
  '三': [
    [Offset(25, 25), Offset(85, 25)],
    [Offset(30, 55), Offset(80, 55)],
    [Offset(15, 88), Offset(95, 88)],
  ],
  '十': [
    [Offset(15, 50), Offset(95, 50)],
    [Offset(55, 10), Offset(55, 100)],
  ],
  '口': [
    [Offset(25, 25), Offset(25, 85)],
    [Offset(25, 25), Offset(85, 25), Offset(85, 85)],
    [Offset(25, 85), Offset(85, 85)],
  ],
};

String _svg(List<List<Offset>> strokes) => '<svg viewBox="0 0 109 109">${[
      for (final stroke in strokes)
        '<path d="M${stroke.first.dx},${stroke.first.dy}${[for (final p in stroke.skip(1)) ' L${p.dx},${p.dy}'].join()}"/>',
    ].join()}</svg>';

final _kanji = [
  for (final (index, MapEntry(key: character, value: strokes)) in _shapes.entries.indexed)
    Kanji(id: 'k$index', character: character, hanviet: 'HV$index', strokeOrderSvg: _svg(strokes)),
];

List<(String, HandwritingShape)> get _pool =>
    [for (final MapEntry(:key, :value) in _shapes.entries) (key, HandwritingShape.fromStrokes(value))];

class _FakeService extends KanjiService {
  final calls = <String?>[];
  Object? failure;

  @override
  Future<Paged<Kanji>> list({int page = 1, int limit = KanjiService.pageSize, String? level, int? radical}) async {
    calls.add(level);
    if (failure != null) throw failure!;
    return Paged(items: _kanji, page: page, limit: limit, total: _kanji.length, totalPages: 1);
  }
}

void main() {
  group('so nét', () {
    test('viết lệch chỗ, to nhỏ khác vẫn nhận đúng chữ', () {
      final drawn = [
        [const Offset(40, 70), const Offset(80, 70)],
        [const Offset(60, 50), const Offset(60, 95)],
      ];
      expect(rankHandwriting(drawn, _pool).first, '十');
    });

    test('sai thứ tự nét hay viết ngược chiều vẫn nhận ra', () {
      final drawn = [
        [const Offset(95, 80), const Offset(15, 80)],
        [const Offset(25, 35), const Offset(85, 35)],
      ];
      expect(rankHandwriting(drawn, _pool).first, '二');
    });

    test('số nét lệch quá xa thì không so; chưa vẽ gì thì không có kết quả', () {
      final one = HandwritingShape.fromStrokes(_shapes['一']!);
      final many = HandwritingShape.fromStrokes([for (var i = 0; i < 8; i++) _shapes['一']!.first]);
      expect(handwritingDistance(one, many), isNull);
      expect(handwritingDistance(one, one), closeTo(0, 1e-9));
      expect(rankHandwriting(const [], _pool), isEmpty);
    });
  });

  group('KanjiHandwritingProvider', () {
    test('nét vẽ xếp lại ứng viên; bỏ nét cuối và viết lại; đổi cấp có bộ đệm', () async {
      final service = _FakeService();
      final provider = KanjiHandwritingProvider(service: service);
      await provider.load('N5');

      provider.addStroke(const [Offset(15, 55), Offset(95, 55)]);
      expect(provider.candidates.first.character, '一');
      provider.addStroke(const [Offset(55, 10), Offset(55, 100)]);
      expect(provider.candidates.first.character, '十');

      provider.undo();
      expect(provider.candidates.first.character, '一');
      provider.clear();
      expect(provider.candidates, isEmpty);

      await provider.load('N4');
      await provider.load('N5');
      expect(service.calls, ['N5', 'N4']);
    });

    test('tải hỏng là lỗi, nét vẫn giữ', () async {
      final provider = KanjiHandwritingProvider(service: _FakeService()..failure = Exception('mất mạng'));
      provider.addStroke(const [Offset(15, 55), Offset(95, 55)]);
      await provider.load('N5');
      expect(provider.pool.errorOrNull, isNotNull);
      expect((provider.strokes.length, provider.candidates.length), (1, 0));
    });
  });

  testWidgets('màn viết tay: vẽ vào ô thì hiện chữ giống, chạm để mở chi tiết', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = <String>[];
    await tester.pumpWidget(MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (context, state) => KanjiHandwritingScreen(level: 'N5', service: _FakeService())),
        GoRoute(
          path: '/kanji/:id',
          builder: (context, state) {
            opened.add(state.pathParameters['id']!);
            return const Scaffold(body: Text('chi tiết'));
          },
        ),
      ]),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Viết chữ vào ô'), findsOneWidget);

    final pad = tester.getRect(find.byType(KanjiHandwritingPad));
    final gesture = await tester.startGesture(pad.topLeft + Offset(pad.width * 0.15, pad.height * 0.5));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(pad.width * 0.07, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Chữ giống nhất (1 nét)'), findsOneWidget);

    await tester.tap(find.text('一'));
    await tester.pumpAndSettle();
    expect(opened, ['k0']);
  });
}
