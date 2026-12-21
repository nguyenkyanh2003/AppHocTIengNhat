import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/hanviet/models/hanviet.dart';
import 'package:apphoctiengnnhat/features/hanviet/providers/hanviet_quiz_provider.dart';
import 'package:apphoctiengnnhat/features/hanviet/providers/kanji_family_provider.dart';
import 'package:apphoctiengnnhat/features/hanviet/screens/hanviet_quiz_screen.dart';
import 'package:apphoctiengnnhat/features/hanviet/services/hanviet_service.dart';
import 'package:apphoctiengnnhat/features/hanviet/widgets/hanviet_text.dart';
import 'package:apphoctiengnnhat/features/hanviet/widgets/kanji_family_section.dart';

const _plain = HanvietQuestion(
  id: 'v1',
  word: '地下鉄',
  reading: 'ちかてつ',
  hanviet: 'ĐỊA HẠ THIẾT',
  isTrap: false,
  choices: ['Tàu điện ngầm', 'Công viên', 'Thức dậy', 'Nhật ký'],
  answer: 0,
  explanation: 'ĐỊA HẠ THIẾT → Tàu điện ngầm',
);

const _trap = HanvietQuestion(
  id: 'trap:勉強',
  word: '勉強',
  reading: 'べんきょう',
  hanviet: 'MIỄN CƯỠNG',
  isTrap: true,
  choices: ['Miễn cưỡng, không tự nguyện', 'Học, học tập', 'Bản đồ', 'Thư'],
  answer: 1,
  explanation: 'Bẫy Hán Việt: 勉強 (MIỄN CƯỠNG) không phải “miễn cưỡng” mà là “học, học tập”.',
);

const _family = KanjiFamily(
  character: '強',
  hanviet: 'Cường',
  words: [
    HanvietWord(id: 'w1', word: '強調', reading: 'きょうちょう', hanviet: 'CƯỜNG ĐIỀU', meaning: 'Nhấn mạnh', level: 'N3'),
  ],
  traps: [
    HanvietTrap(
      word: '勉強',
      reading: 'べんきょう',
      hanviet: 'MIỄN CƯỠNG',
      literal: 'miễn cưỡng, không tự nguyện',
      meaning: 'học, học tập',
      level: 'N5',
    ),
  ],
);

class _FakeService extends HanvietService {
  _FakeService({this.questions = const [_plain, _trap]});

  final List<HanvietQuestion> questions;
  final levels = <String>[];
  final addedToReview = <String>[];
  Object? failQuiz;

  /// Lần thêm vào lịch ôn kế tiếp lỗi với từ này.
  String? failReviewFor;

  @override
  Future<void> addToReview(String vocabularyId) async {
    if (failReviewFor == vocabularyId) {
      failReviewFor = null;
      throw NetworkException('Mất mạng');
    }
    addedToReview.add(vocabularyId);
  }

  @override
  Future<List<HanvietQuestion>> quiz({required String level, int count = 10}) async {
    levels.add(level);
    if (failQuiz case final error?) throw error;
    return questions;
  }

  @override
  Future<KanjiFamily> family(String kanjiId) async => _family;
}

Widget _app(Widget child) => MaterialApp.router(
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
        GoRoute(path: '/', builder: (context, state) => child),
        GoRoute(path: '/hanviet', builder: (context, state) => const Text('màn luyện Hán Việt')),
      ]),
    );

void main() {
  group('HanvietQuizProvider', () {
    test('chấm ngay khi chọn, mỗi câu chỉ chấm một lần, câu sai được nhớ lại', () async {
      final provider = HanvietQuizProvider(service: _FakeService());
      await provider.start(level: 'N4');
      expect((provider.level, provider.total, provider.index), ('N4', 2, 0));

      provider.pick(0);
      provider.pick(1);
      expect((provider.picked, provider.correctCount), (0, 1), reason: 'chọn lại không đổi kết quả');

      provider.next();
      provider.pick(0);
      expect(provider.missed.single.id, 'trap:勉強');

      provider.next();
      expect(provider.isFinished, isTrue);
      expect(provider.current, isNull);
    });

    test('chưa chọn thì không sang câu sau', () async {
      final provider = HanvietQuizProvider(service: _FakeService());
      await provider.start();
      provider.next();
      expect(provider.index, 0);
    });

    test('làm lượt mới xoá điểm cũ; đổi cấp thì tải bộ câu của cấp đó', () async {
      final service = _FakeService();
      final provider = HanvietQuizProvider(service: service);
      await provider.start(level: 'N5');
      provider.pick(1);

      await provider.start(level: 'N3');
      expect((provider.correctCount, provider.picked), (0, null));
      expect(provider.missed, isEmpty);
      expect(service.levels, ['N5', 'N3']);
    });

    test('chọn cấp thì dừng ở màn mở đầu; làm lượt mới thì vào thẳng câu đầu', () async {
      final provider = HanvietQuizProvider(service: _FakeService());
      await provider.start(level: 'N5');
      expect(provider.hasBegun, isFalse, reason: 'chưa bấm Bắt đầu thì chưa vào câu nào');

      provider.begin();
      expect(provider.hasBegun, isTrue);
      await provider.start();
      expect(provider.hasBegun, isTrue, reason: 'Làm lượt mới giữ nguyên cấp đã chọn');

      await provider.start(level: 'N4');
      expect(provider.hasBegun, isFalse, reason: 'đổi cấp là chọn lại từ màn mở đầu');
    });

    test('đưa từ sai vào lịch ôn: bỏ câu bẫy; lỗi giữa chừng thì lần sau chỉ gửi từ còn thiếu', () async {
      const second = HanvietQuestion(
        id: 'v2',
        word: '公園',
        reading: 'こうえん',
        hanviet: 'CÔNG VIÊN',
        isTrap: false,
        choices: ['Công viên', 'Tàu điện ngầm', 'Thức dậy', 'Nhật ký'],
        answer: 0,
        explanation: 'CÔNG VIÊN → Công viên',
      );
      final service = _FakeService(questions: const [_plain, _trap, second]);
      final provider = HanvietQuizProvider(service: service);
      await provider.start();
      for (var i = 0; i < 3; i++) {
        provider.pick(3);
        provider.next();
      }
      expect(provider.missed, hasLength(3));
      expect(provider.reviewable.map((question) => question.id), ['v1', 'v2']);

      service.failReviewFor = 'v2';
      await provider.addMissedToReview();
      expect(provider.reviewAdd.errorOrNull, contains('公園'));
      expect(service.addedToReview, ['v1']);

      await provider.addMissedToReview();
      expect(service.addedToReview, ['v1', 'v2'], reason: 'v1 đã có thẻ, không gửi lại');
      expect(provider.reviewAdd.valueOrNull, 2);

      await provider.start();
      expect(provider.reviewAdd, isA<ViewIdle<int>>(), reason: 'lượt mới, nút mới');
    });

    test('tải hỏng thì báo lỗi để màn hiện nút thử lại', () async {
      final provider = HanvietQuizProvider(service: _FakeService()..failQuiz = NetworkException('Mất mạng'));
      await provider.start();
      expect(provider.questions, isA<ViewFailure<List<HanvietQuestion>>>());
    });
  });

  group('HanvietText', () {
    test('tô âm của đúng chữ khi số âm khớp số chữ Hán', () {
      expect(HanvietText.focusIndex('政治', 'CHÍNH TRỊ', '治'), 1);
      expect(HanvietText.focusIndex('勉強します', 'MIỄN CƯỠNG', '強'), 1, reason: 'đuôi kana không có âm');
      expect(HanvietText.focusIndex('人々', 'NHÂN NHÂN', '人'), 0);
      expect(HanvietText.focusIndex('強い', 'CƯỜNG, CƯỠNG', '強'), isNull, reason: 'hai cách đọc: không đoán bừa');
      expect(HanvietText.focusIndex('学校', 'HỌC HIỆU', '生'), isNull);
    });
  });

  testWidgets('màn luyện: chọn sai câu bẫy thì hiện lời giải thích, cuối lượt xem lại câu sai', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(HanvietQuizScreen(service: _FakeService())));
    await tester.pumpAndSettle();

    // Chọn cấp ở màn mở đầu; vào câu rồi thì dải cấp biến mất, không đổi được giữa lượt.
    expect(find.text('2 câu ở trình độ N5'), findsOneWidget);
    expect(find.text('N4'), findsOneWidget);
    expect(find.text('地下鉄'), findsNothing);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(find.text('N4'), findsNothing);

    expect(find.text('地下鉄'), findsOneWidget);
    expect(find.text('ĐỊA HẠ THIẾT'), findsOneWidget);
    expect(find.text('ちかてつ'), findsNothing, reason: 'cách đọc chỉ hiện sau khi chọn');

    await tester.tap(find.text('Tàu điện ngầm'));
    await tester.pumpAndSettle();
    expect(find.text('Đúng rồi'), findsOneWidget);
    expect(find.text('ちかてつ'), findsOneWidget);

    await tester.tap(find.text('Câu tiếp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miễn cưỡng, không tự nguyện'));
    await tester.pumpAndSettle();
    expect(find.text('Đây là một bẫy Hán Việt'), findsOneWidget);

    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('1/2 câu đúng'), findsOneWidget);
    expect(find.textContaining('không phải “miễn cưỡng”'), findsOneWidget);
    expect(find.text('Làm lượt mới'), findsOneWidget);
    expect(find.textContaining('lịch ôn'), findsNothing, reason: 'chỉ sai câu bẫy: không có từ nào để ôn');
  });

  testWidgets('cuối lượt: một bấm đưa các từ sai vào lịch ôn, rồi nói khi nào gặp lại', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = _FakeService();

    await tester.pumpWidget(_app(HanvietQuizScreen(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Công viên'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Câu tiếp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học, học tập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ôn lại từ này trong lịch ôn'));
    await tester.pumpAndSettle();

    expect(service.addedToReview, ['v1']);
    expect(find.text('Đã thêm 1 từ vào lịch ôn. Gặp lại từ ngày mai.'), findsOneWidget);
  });

  testWidgets('trang Kanji: họ từ tô âm của chữ, bẫy gạch nghĩa sai, nút mở trò luyện', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final provider = KanjiFamilyProvider(service: _FakeService());
    await provider.load('k1');
    await tester.pumpWidget(_app(ChangeNotifierProvider.value(
      value: provider,
      child: const Scaffold(body: SingleChildScrollView(child: KanjiFamilySection())),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Đoán nghĩa qua Hán Việt'), findsOneWidget);
    expect(find.text('Nhớ âm CƯỜNG là dễ đoán nghĩa những từ này:'), findsOneWidget);
    expect(find.text('強調'), findsOneWidget);
    expect(find.text('Bẫy Hán Việt'), findsOneWidget);
    expect(find.textContaining('học, học tập', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Luyện đoán nghĩa qua Hán Việt'));
    await tester.pumpAndSettle();
    expect(find.text('màn luyện Hán Việt'), findsOneWidget);
  });
}
