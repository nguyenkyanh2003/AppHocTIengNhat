import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_strokes.dart';
import 'package:apphoctiengnnhat/features/kanji/models/stroke_matcher.dart';
import 'package:apphoctiengnnhat/features/kanji/providers/kanji_writing_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_detail_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_writing_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/kanji_writing_pad.dart';

/// Chữ 人 rút gọn từ KanjiVG đúng như `import-kanji-strokes.js` lưu: nét 1 là
/// nét phẩy từ trên xuống trái, nét 2 là nét mác từ giữa xuống phải.
const _hito = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 109 109" data-radical="人" '
    'data-source="KanjiVG r20260714 (CC BY-SA 3.0)">'
    '<path d="M54.5,13.25c0.07,1.3,0.33,3.45-0.15,5.21C51.25,30,40.75,65,14.25,86.17"/>'
    '<path d="M51.25,46.5c5.75,6.5,22.25,26.5,30.35,33.57c2.66,2.32,5.4,3.31,9.4,3.68"/>'
    '</svg>';

Kanji _kanji({String? svg = _hito}) => Kanji.fromJson({
      '_id': 'k1',
      'character': '人',
      'hanviet': 'Nhân',
      'meaning': 'người',
      'level': 'N5',
      'onyomi': ['ジン', 'ニン'],
      'kunyomi': ['ひと'],
      'stroke_order_svg': svg,
    });

class _FakeKanjiService extends KanjiService {
  _FakeKanjiService(this.kanji);

  final Kanji kanji;

  @override
  Future<Kanji> detail(String id) async => kanji;
}

Widget _app(Widget child) => MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      home: child,
    );

void main() {
  group('đọc nét KanjiVG', () {
    test('đúng số nét, bộ thủ, điểm đặt bút và nhấc bút', () {
      final strokes = KanjiStrokes.parse(_hito)!;

      expect(strokes.count, 2);
      expect(strokes.radical, '人');
      expect(strokes.points.first.first, offsetMoreOrLessEquals(const Offset(54.5, 13.25), epsilon: 0.01));
      expect(strokes.points.first.last, offsetMoreOrLessEquals(const Offset(14.25, 86.17), epsilon: 0.05));
      expect(strokes.points.last.last, offsetMoreOrLessEquals(const Offset(91, 83.75), epsilon: 0.05));
    });

    test('lệnh S tương đối lấy điểm điều khiển đối xứng của nét C trước', () {
      final path = parseSvgPathData('M0,0c10,0,20,10,20,20s10,20,20,20');
      final end = samplePath(path, 8).last;
      expect(end, offsetMoreOrLessEquals(const Offset(40, 40), epsilon: 0.01));
    });

    test('chưa có dữ liệu hoặc dữ liệu hỏng thì trả null, không vẽ chữ sai', () {
      expect(KanjiStrokes.parse(null), isNull);
      expect(KanjiStrokes.parse(''), isNull);
      expect(KanjiStrokes.parse('<svg></svg>'), isNull);
      expect(KanjiStrokes.parse('<svg><path d="M1,2L"/></svg>'), isNull);
    });
  });

  group('chấm một nét', () {
    final reference = KanjiStrokes.parse(_hito)!.points.first;

    test('vẽ trùng nét mẫu, hay lệch tay vài đơn vị, đều là đúng', () {
      expect(matchStroke(reference, reference), StrokeVerdict.correct);
      // Tay run nhẹ và lệch hẳn sang một bên vài đơn vị (khung 109).
      final shaky = [for (final (i, p) in reference.indexed) p + Offset(4 * math.sin(i / 2), 4)];
      expect(matchStroke(shaky, reference), StrokeVerdict.correct);
    });

    test('đúng chỗ nhưng ngược chiều là lỗi riêng', () {
      expect(matchStroke(reference.reversed.toList(), reference), StrokeVerdict.reversed);
    });

    test('viết sang chỗ khác hay viết nhầm nét kia là sai', () {
      final shifted = [for (final p in reference) p + const Offset(40, 0)];
      expect(matchStroke(shifted, reference), StrokeVerdict.mismatch);
      expect(matchStroke(KanjiStrokes.parse(_hito)!.points.last, reference), StrokeVerdict.mismatch);
    });

    test('chạm một cái chưa thành nét', () {
      expect(matchStroke(const [Offset(50, 50), Offset(51, 50)], reference), StrokeVerdict.tooShort);
    });

    test('nét dài mà chỉ vẽ một đoạn ngắn ở đầu thì chưa đúng', () {
      expect(matchStroke(reference.take(8).toList(), reference), isNot(StrokeVerdict.correct));
    });
  });

  group('lượt luyện viết', () {
    late KanjiStrokes strokes;
    setUp(() => strokes = KanjiStrokes.parse(_hito)!);

    test('viết đúng lần lượt từng nét thì xong chữ, không lỗi', () {
      final writing = KanjiWritingProvider(strokes: strokes);
      expect(writing.submit(strokes.points[0]), StrokeVerdict.correct);
      expect(writing.done, 1);
      writing.submit(strokes.points[1]);
      expect(writing.isComplete, isTrue);
      expect(writing.isPerfect, isTrue);
    });

    test('viết sai thứ tự nét thì không được tính', () {
      final writing = KanjiWritingProvider(strokes: strokes);
      expect(writing.submit(strokes.points[1]), StrokeVerdict.mismatch);
      expect(writing.done, 0);
      expect(writing.totalMisses, 1);
    });

    test('sai 3 lần liền ở một nét thì tự hiện gợi ý, viết đúng thì tắt', () {
      final writing = KanjiWritingProvider(strokes: strokes);
      final wrong = [for (final p in strokes.points[0]) p + const Offset(40, 0)];
      for (var i = 0; i < KanjiWritingProvider.hintAfterMisses - 1; i++) {
        writing.submit(wrong);
      }
      expect(writing.isHinting, isFalse);
      writing.submit(wrong);
      expect(writing.isHinting, isTrue);
      expect(writing.hintsUsed, 1);

      writing.submit(strokes.points[0]);
      expect(writing.isHinting, isFalse);
      expect(writing.isPerfect, isFalse);
    });

    test('đổi mức luyện thì viết lại từ đầu', () {
      final writing = KanjiWritingProvider(strokes: strokes)..submit(strokes.points[0]);
      writing.setMode(WritingMode.free);
      expect(writing.mode, WritingMode.free);
      expect(writing.done, 0);
    });
  });

  group('màn luyện viết', () {
    testWidgets('kéo tay theo đúng nét thì sang nét kế tiếp, viết hết thì chúc mừng', (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(KanjiWritingScreen(kanjiId: 'k1', service: _FakeKanjiService(_kanji()))));
      await tester.pumpAndSettle();
      expect(find.text('Viết nét 1 / 2'), findsOneWidget);

      final strokes = KanjiStrokes.parse(_hito)!;
      final pad = tester.getRect(find.byType(KanjiWritingPad));
      final side = pad.shortestSide;
      final origin = pad.center - Offset(side / 2, side / 2);
      Future<void> trace(List<Offset> points) async {
        Offset toScreen(Offset p) => origin + p * (side / KanjiStrokes.box);
        final gesture = await tester.startGesture(toScreen(points.first));
        for (final point in points.skip(1)) {
          await gesture.moveTo(toScreen(point));
        }
        await gesture.up();
        await tester.pump();
      }

      await trace(strokes.points[0]);
      expect(find.text('Viết nét 2 / 2'), findsOneWidget);

      await trace(strokes.points[1].reversed.toList());
      expect(find.textContaining('Ngược chiều'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));

      await trace(strokes.points[1]);
      expect(find.text('Hoàn thành!'), findsOneWidget);
      expect(find.text('Sai 1 lần · dùng 0 gợi ý'), findsOneWidget);
      expect(find.text('Thử mức Gợi ý'), findsOneWidget);
    });

    testWidgets('chữ chưa có dữ liệu nét thì nói rõ, không mở ô viết', (tester) async {
      await tester.pumpWidget(_app(KanjiWritingScreen(kanjiId: 'k1', service: _FakeKanjiService(_kanji(svg: null)))));
      await tester.pumpAndSettle();
      expect(find.byType(KanjiWritingPad), findsNothing);
      expect(find.textContaining('chưa có dữ liệu nét'), findsOneWidget);
    });

    testWidgets('trang chi tiết ghi số nét, bộ thủ và có thẻ thứ tự nét', (tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(KanjiDetailScreen(kanjiId: 'k1', service: _FakeKanjiService(_kanji()))));
      await tester.pumpAndSettle();
      expect(find.text('2 nét'), findsOneWidget);
      expect(find.text('Bộ 人'), findsOneWidget);
      expect(find.text('Thứ tự nét'), findsOneWidget);
      expect(find.text('Luyện viết'), findsOneWidget);
      expect(find.text('Nét 2 / 2'), findsOneWidget, reason: 'hoạt ảnh chạy hết tới nét cuối');
    });
  });
}
