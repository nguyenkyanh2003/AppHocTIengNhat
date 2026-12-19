import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana_progress.dart';
import 'package:apphoctiengnnhat/features/kana/providers/kana_chart_provider.dart';
import 'package:apphoctiengnnhat/features/kana/providers/kana_practice_provider.dart';
import 'package:apphoctiengnnhat/features/kana/screens/kana_chart_screen.dart';
import 'package:apphoctiengnnhat/features/kana/screens/kana_practice_screen.dart';
import 'package:apphoctiengnnhat/features/kana/screens/kana_writing_screen.dart';
import 'package:apphoctiengnnhat/features/kana/services/kana_progress_service.dart';
import 'package:apphoctiengnnhat/features/kana/services/kana_strokes_service.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/kanji_writing_pad.dart';

/// Kho tiến độ trong bộ nhớ; [failSave] làm lần lưu kế tiếp lỗi.
class _MemoryService extends KanaProgressService {
  _MemoryService([Map<String, KanaProgress>? store]) : store = store ?? {};

  final Map<String, KanaProgress> store;
  bool failSave = false;

  @override
  Future<KanaProgress> load(String userKey) async => store[userKey] ?? const KanaProgress();

  @override
  Future<void> save(String userKey, KanaProgress progress) async {
    if (failSave) throw StateError('đầy bộ nhớ');
    store[userKey] = progress;
  }
}

class _SignedIn extends AuthProvider {
  @override
  bool get isAuthenticated => true;
}

KanaProgress _learned(String characters) {
  var progress = const KanaProgress();
  for (final character in characters.split('')) {
    progress = progress.record(character, correct: true).record(character, correct: true);
  }
  return progress;
}

Widget _app(Widget home) => MaterialApp.router(
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (context, state) => home),
        GoRoute(
          path: '/kana/practice',
          builder: (context, state) => Text('luyện ${state.uri.queryParameters}'),
        ),
        GoRoute(path: '/register', builder: (context, state) => const Text('màn đăng ký')),
        GoRoute(path: '/kana/:char/write', builder: (context, state) => Text('viết ${state.pathParameters['char']}')),
      ]),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('học thử chưa đăng nhập', () {
    test('tài khoản đăng nhập đầu tiên nhận phần học thử; chữ đã thuộc sẵn không bị hạ', () async {
      final service = KanaProgressService();
      await service.save('u1', _learned('い').record('あ', correct: true));
      await service.save(KanaProgressService.guestKey, _learned('あ').record('い', correct: true));

      final mine = await service.load('u1');
      expect((mine.isLearned('あ'), mine.isLearned('い')), (true, true));

      // Đọc lại từ máy: đã lưu vào tài khoản, và phần học thử không còn để cộng cho người khác.
      expect((await service.load('u1')).isLearned('あ'), isTrue);
      expect((await service.load(KanaProgressService.guestKey)).streaks, isEmpty);
      expect((await service.load('u2')).streaks, isEmpty);
    });

    Future<void> pumpChart(WidgetTester tester, AuthProvider auth, {bool practised = true}) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth,
        child: _app(KanaChartScreen(service: _MemoryService({if (practised) 'guest': _learned('あ')}))),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('khách vừa mở bảng thì chưa bị mời: bảng chữ đứng trước', (tester) async {
      await pumpChart(tester, AuthProvider(), practised: false);

      expect(find.text('Bạn đang học thử'), findsNothing);
      expect(find.text('0/46 đã thuộc'), findsOneWidget);
    });

    testWidgets('khách đã luyện thì thấy lời mời tạo tài khoản, bấm là tới màn đăng ký', (tester) async {
      await pumpChart(tester, AuthProvider());

      expect(find.text('Bạn đang học thử'), findsOneWidget);
      await tester.tap(find.text('Tạo tài khoản miễn phí'));
      await tester.pumpAndSettle();
      expect(find.text('màn đăng ký'), findsOneWidget);
    });

    testWidgets('đã đăng nhập thì không có lời mời', (tester) async {
      await pumpChart(tester, _SignedIn());

      expect(find.text('Bạn đang học thử'), findsNothing);
      expect(find.text('1/46 đã thuộc'), findsOneWidget);
    });
  });

  group('kho tiến độ trên máy', () {
    test('mỗi tài khoản một bản, đọc lại đúng thứ đã lưu', () async {
      final service = KanaProgressService();
      await service.save('u1', _learned('あい'));

      expect((await service.load('u1')).isLearned('い'), isTrue);
      expect((await service.load('u2')).streaks, isEmpty);
    });
  });

  group('KanaPracticeProvider', () {
    test('luyện hàng đầu tiên còn chữ chưa thuộc, lưu sau mỗi câu', () async {
      final service = _MemoryService({'u1': _learned('あいうえお')});
      final practice = KanaPracticeProvider(service: service, random: Random(3));

      await practice.start(userKey: 'u1', script: KanaScript.hiragana);
      expect(practice.row?.labelOf(KanaScript.hiragana), 'か');
      expect(practice.total, 10 + 4);

      final question = practice.current!;
      await practice.pick(question.answer);
      expect(practice.correctCount, 1);
      expect(service.store['u1']!.streaks[question.character], greaterThanOrEqualTo(1));

      await practice.pick((question.answer + 1) % 4);
      expect(practice.correctCount, 1, reason: 'mỗi câu chỉ chấm một lần');
    });

    test('đọc đúng cả lượt thì thuộc cả hàng; sai thì chữ đó vào danh sách xem lại', () async {
      final practice = KanaPracticeProvider(service: _MemoryService(), random: Random(5));
      await practice.start(userKey: 'u1', script: KanaScript.katakana, row: kanaRows.first);

      var first = true;
      while (!practice.isFinished) {
        final question = practice.current!;
        // Câu đầu đọc sai, còn lại đúng.
        await practice.pick(first ? (question.answer + 1) % 4 : question.answer);
        first = false;
        practice.next();
      }

      expect(practice.missed, hasLength(1));
      expect(practice.correctCount, 9);
      // Chữ sai ở câu đầu vẫn còn lần hỏi thứ hai, nhưng một lần đúng chưa đủ thuộc.
      expect(practice.rowLearned, 4);
    });

    test('lưu lỗi thì báo, lượt vẫn làm tiếp được', () async {
      final service = _MemoryService()..failSave = true;
      final practice = KanaPracticeProvider(service: service, random: Random(1));
      await practice.start(userKey: 'u1', script: KanaScript.hiragana);

      await practice.pick(practice.current!.answer);
      practice.next();

      expect(practice.saveError, isNotNull);
      expect(practice.index, 1);
    });
  });

  test('bảng chữ: đổi loại chữ, đọc lại tiến độ mà không qua trạng thái tải', () async {
    final service = _MemoryService();
    final chart = KanaChartProvider(service: service);
    await chart.load('u1');
    expect(chart.progress.valueOrNull?.streaks, isEmpty);

    chart.setScript(KanaScript.katakana);
    expect(chart.script, KanaScript.katakana);

    service.store['u1'] = _learned('ア');
    final refreshing = chart.refresh();
    expect(chart.progress, isA<ViewData<KanaProgress>>());
    await refreshing;
    expect(chart.progress.valueOrNull?.isLearned('ア'), isTrue);
  });

  testWidgets('màn bảng chữ: ô đã thuộc đọc ra "đã thuộc", chạm ô mở chữ to và lối tập viết', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(_app(KanaChartScreen(service: _MemoryService({'guest': _learned('あいうえお')}))));
    await tester.pumpAndSettle();

    expect(find.text('5/46 đã thuộc'), findsOneWidget);
    expect(find.bySemanticsLabel('あ, a, đã thuộc'), findsOneWidget);
    expect(find.bySemanticsLabel('か, ka'), findsOneWidget);
    expect(find.text('Luyện hàng か'), findsOneWidget);

    await tester.tap(find.text('Katakana カタカナ'));
    await tester.pumpAndSettle();
    expect(find.text('0/46 đã thuộc'), findsOneWidget);
    expect(find.text('Luyện hàng ア'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('カ, ka'));
    await tester.pumpAndSettle();
    expect(find.text('Hiragana: か'), findsOneWidget);
    await tester.tap(find.text('Tập viết'));
    await tester.pumpAndSettle();
    expect(find.text('viết カ'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('nút luyện mở đúng loại chữ; âm ghép không có lối tập viết', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(_app(KanaChartScreen(service: _MemoryService())));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.bySemanticsLabel('きゃ, kya'), 300);
    // Kéo thêm một nhịp: ô vừa ló khỏi mép dưới thì điểm giữa của nó còn khuất.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('きゃ, kya'));
    await tester.pumpAndSettle();
    expect(find.text('Tập viết'), findsNothing);
    await tester.tap(find.text('Luyện hàng này'));
    await tester.pumpAndSettle();
    expect(find.text('luyện {script: hiragana, row: ${kanaRows.indexWhere((row) => row.labelOf(KanaScript.hiragana) == 'きゃ')}}'),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('màn luyện: chọn là biết đúng sai, cuối lượt nói hàng đã thuộc mấy chữ', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(KanaPracticeScreen(
      script: KanaScript.hiragana,
      rowIndex: 0,
      service: _MemoryService(),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Luyện hàng あ'), findsOneWidget);

    for (var step = 0; step < 10; step++) {
      final character = find.byWidgetPredicate((widget) => widget is Text && widget.semanticsLabel?.startsWith('Chữ ') == true);
      final shown = (tester.widget<Text>(character).data)!;
      final romaji = allKana.firstWhere((kana) => kana.hiragana == shown).romaji;
      await tester.tap(find.text(romaji));
      await tester.pumpAndSettle();
      expect(find.textContaining('Đúng rồi'), findsOneWidget);
      await tester.tap(find.text(step == 9 ? 'Xem kết quả' : 'Câu tiếp'));
      await tester.pumpAndSettle();
    }

    expect(find.text('10/10 câu đúng'), findsOneWidget);
    expect(find.text('Đã thuộc cả hàng あ.'), findsOneWidget);
    expect(find.text('Luyện hàng tiếp theo'), findsOneWidget);
  });

  testWidgets('tập viết dùng ô viết của Kanji với nét mẫu đi kèm app; âm ghép thì nói rõ', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Nét mẫu là đúng tệp asset đi kèm app, đọc sẵn để khỏi chờ I/O thật; ô
    // viết có hoạt ảnh gợi ý chạy mãi nên pump từng nhịp thay vì chờ yên.
    final service = KanaStrokesService(
      bundle: _FileBundle(File(KanaStrokesService.asset).readAsStringSync()),
    );
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(_app(KanaWritingScreen(character: 'ぬ', service: service)));
    await settle();
    expect(find.byType(KanjiWritingPad), findsOneWidget);
    expect(find.text('nu'), findsOneWidget);
    expect(find.textContaining('KanjiVG'), findsOneWidget);

    await tester.pumpWidget(_app(KanaWritingScreen(character: 'きゃ', service: service)));
    await settle();
    expect(find.text('Chữ này chưa có nét mẫu để tập viết.'), findsOneWidget);
  });
}

/// Bundle trả đúng một chuỗi cho mọi khoá: đủ cho [KanaStrokesService].
class _FileBundle extends CachingAssetBundle {
  _FileBundle(this._content);

  final String _content;

  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(Uint8List.fromList(utf8.encode(_content)));

  @override
  Future<String> loadString(String key, {bool cache = true}) async => _content;
}
