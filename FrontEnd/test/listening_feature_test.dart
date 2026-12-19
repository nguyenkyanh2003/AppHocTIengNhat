import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'package:apphoctiengnnhat/app/app_providers.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/listening/models/listening.dart';
import 'package:apphoctiengnnhat/features/listening/models/listening_topics.dart';
import 'package:apphoctiengnnhat/features/listening/providers/listening_provider.dart';
import 'package:apphoctiengnnhat/features/listening/providers/listening_session_provider.dart';
import 'package:apphoctiengnnhat/features/listening/screens/listening_list_screen.dart';
import 'package:apphoctiengnnhat/features/listening/screens/listening_session_screen.dart';
import 'package:apphoctiengnnhat/features/listening/services/listening_service.dart';
import 'package:apphoctiengnnhat/features/listening/widgets/listening_audio.dart';

const _track = 'x05-1';

Map<String, Object?> _summary(
  String id, {
  int lesson = 5,
  int topic = 3,
  String topicVi = 'Đồ ăn',
  String titleVi = 'Món ăn yêu thích',
}) =>
    {
      'id': id,
      'book': 'starter',
      'book_name_ja': '入門',
      'cefr': 'A1',
      'lesson': lesson,
      'lesson_title_ja': '何が好きですか？',
      'lesson_title_vi': 'Bạn thích món gì?',
      'topic': topic,
      'topic_ja': '食べ物',
      'topic_vi': topicVi,
      'topic_mark': '食',
      'no': 1,
      'title_ja': '好きな食べ物',
      'title_vi': titleVi,
      'clip_count': 2,
    };

Map<String, Object?> _question(int n, String type, List<String> choices, {String? text, int clip = 0}) => {
      'id': 'q$n',
      'type': type,
      'prompt': 'Đề câu $n',
      'clip': clip,
      'text': text,
      'choices': choices,
      'line': type == 'gist' ? null : {'clip': clip, 'index': 0},
    };

final _session = {
  ..._summary(_track),
  'seed': 4242,
  'keywords': [
    {'word': '魚', 'reading': 'さかな'},
  ],
  'clips': [
    {
      'index': 0,
      'code': '05-01',
      'url': '/media/listening/a%5B1%5D.mp3',
      'lines': [
        {'index': 0, 'speaker': 'Mai', 'text': '魚、好きですか？', 'ruby': '{魚|さかな}、{好|す}きですか？'},
        {'index': 1, 'speaker': 'Tanaka', 'text': 'はい、大好きです。', 'ruby': 'はい、{大好|だいす}きです。'},
      ],
    },
    {
      'index': 1,
      'code': '05-02',
      'url': '/media/listening/b.mp3',
      'lines': [
        {'index': 0, 'speaker': null, 'text': 'いらっしゃいませ。', 'ruby': 'いらっしゃいませ。'},
      ],
    },
  ],
  'questions': [
    _question(1, 'gist', ['Món ăn yêu thích', 'Đi tàu', 'Hỏi đường', 'Gọi điện']),
    _question(2, 'fill_blank', ['さかな', 'にく', 'やさい', 'くだもの'], text: '＿＿、{好|す}きですか？'),
    _question(3, 'speaker', ['Mai', 'Tanaka'], text: '{魚|さかな}、{好|す}きですか？'),
    _question(4, 'hear_sentence', ['いらっしゃいませ。', 'ありがとう。', 'すみません。'], clip: 1),
  ],
};

/// Máy chủ giả: đáp án luôn là phương án 0; ghi lại các bài nộp và quyển được hỏi.
class _Server {
  final submissions = <Map<String, dynamic>>[];
  final books = <String?>[];
  var failSubmit = false;

  http.Client get client => MockClient((request) async {
        final path = request.url.path;
        Object body = const {'data': []};
        var status = 200;
        if (path.endsWith('/listening/tracks')) {
          final book = request.url.queryParameters['book'];
          books.add(book);
          final tracks = book == 'starter'
              ? [
                  _summary('x05-1'),
                  _summary('x13-1', lesson: 13, topic: 7, topicVi: 'Mua sắm', titleVi: 'Hỏi giá ở cửa hàng'),
                ]
              : const <Object>[];
          body = {'data': tracks, 'total': tracks.length};
        } else if (path.endsWith('/listening/tracks/$_track')) {
          body = {'data': _session};
        } else if (path.endsWith('/listening/tracks/$_track/submit')) {
          if (failSubmit) {
            status = 500;
            body = {'message': 'Máy chủ đang bận.'};
          } else {
            final sent = jsonDecode(request.body) as Map<String, dynamic>;
            submissions.add(sent);
            final answers = {for (final a in sent['answers'] as List) a['question_id']: a['choice']};
            final review = [
              for (final id in ['q1', 'q2', 'q3', 'q4'])
                {'question_id': id, 'answer': 0, 'choice': answers[id], 'correct': answers[id] == 0},
            ];
            final correct = review.where((r) => r['correct'] == true).length;
            body = {
              'data': {
                '_id': 'r1',
                'track_id': _track,
                'score': (correct * 100 / 4).round(),
                'correct_count': correct,
                'total_questions': 4,
                'passed': correct >= 3,
                'review': review,
                'xp': {'awarded': 10, 'remaining': 0},
              },
            };
            status = 201;
          }
        }
        return http.Response.bytes(utf8.encode(jsonEncode(body)), status,
            headers: const {'content-type': 'application/json; charset=utf-8'});
      });
}

/// Trình phát giả: không cần plugin, ghi lại các lệnh nhận được.
class _FakeController extends VideoPlayerController {
  _FakeController(super.url, {this.fail = false}) : super.networkUrl();

  final bool fail;
  final calls = <String>[];

  @override
  Future<void> initialize() async {
    if (fail) throw Exception('404');
    value = value.copyWith(duration: const Duration(seconds: 12), isInitialized: true);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async => calls.add('seek ${position.inSeconds}');

  @override
  Future<void> setPlaybackSpeed(double speed) async => calls.add('speed $speed');

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    await super.dispose();
  }
}

Widget _app(Widget screen, {TextScaler textScaler = TextScaler.noScaling}) => MultiProvider(
      providers: createAppProviders(),
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('vi', 'VN')],
        locale: const Locale('vi', 'VN'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        routerConfig: GoRouter(routes: [GoRoute(path: '/', builder: (context, state) => screen)]),
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('mô hình và service', () {
    test('tách furigana: chữ Hán kèm cách đọc, kana đứng riêng', () {
      expect(rubyParts('{魚|さかな}、{好|す}きですか？'), [
        (base: '魚', reading: 'さかな'),
        (base: '、', reading: null),
        (base: '好', reading: 'す'),
        (base: 'きですか？', reading: null),
      ]);
      expect(rubyParts('いらっしゃいませ。'), [(base: 'いらっしゃいませ。', reading: null)]);
    });

    test('đọc lượt nghe: đoạn, câu thoại theo vị trí, câu hỏi không có đáp án', () {
      final session = ListeningSession.fromJson(_session);
      expect(session.track.titleVi, 'Món ăn yêu thích');
      expect(session.track.topic, 3);
      expect(session.track.clipCount, 2);
      expect(session.keywords.single, (word: '魚', reading: 'さかな'));
      expect(session.clips.map((c) => c.code), ['05-01', '05-02']);
      expect(session.clips.last.lines.single.speaker, isNull);
      expect(session.questions.map((q) => q.type), [
        ListeningQuestionType.gist,
        ListeningQuestionType.fillBlank,
        ListeningQuestionType.speaker,
        ListeningQuestionType.hearSentence,
      ]);
      expect(session.questions.first.line, isNull);
      expect(session.questions.last.clip, 1);
      expect(session.lineAt((clip: 0, index: 1))?.speaker, 'Tanaka');
      expect(session.lineAt((clip: 1, index: 5)), isNull);
      expect(session.lineAt((clip: 9, index: 0)), isNull);
      expect(session.lineAt(null), isNull);
      expect(ListeningQuestionType.fromCode('la'), ListeningQuestionType.hearSentence);
      expect(listeningBook('la').code, 'starter');
    });

    test('danh sách hỏi theo quyển', () async {
      final server = _Server();
      final tracks = await http.runWithClient(
        () => ListeningService().tracks(book: 'starter'),
        () => server.client,
      );
      expect(server.books, ['starter']);
      expect(tracks.map((t) => t.id), ['x05-1', 'x13-1']);
    });

    test('nộp bài gửi đúng lượt, hạt giống và vị trí phương án', () async {
      final server = _Server();
      final result = await http.runWithClient(
        () => ListeningService().submit(_track, attemptId: 'att-1', seed: 4242, answers: {'q1': 0, 'q2': 3}),
        () => server.client,
      );
      expect(server.submissions.single, {
        'attempt_id': 'att-1',
        'seed': 4242,
        'answers': [
          {'question_id': 'q1', 'choice': 0},
          {'question_id': 'q2', 'choice': 3},
        ],
      });
      expect(result.correctCount, 1);
      expect(result.reviewOf('q3')?.choice, isNull);
      expect(result.xp?.awarded, 10);
    });
  });

  group('trình phát', () {
    test('phát từ đầu, bấm lại thì dừng, đổi đoạn thì đóng đoạn cũ', () async {
      final opened = <_FakeController>[];
      final audio = ListeningAudio(open: (url) {
        final controller = _FakeController(url);
        opened.add(controller);
        return controller;
      });
      const a = 'http://x/a.mp3', b = 'http://x/b.mp3';

      await audio.toggle(a);
      expect(audio.isActive(a), isTrue);
      expect(audio.durationOf(a), const Duration(seconds: 12));
      expect(opened.single.calls, ['speed 1.0', 'seek 0', 'play']);

      await audio.toggle(a);
      expect(audio.isActive(a), isFalse);
      expect(audio.status, ListeningAudioStatus.idle);

      await audio.toggleSpeed();
      expect(audio.isSlow, isTrue);
      await audio.play(b);
      expect(opened.first.calls.last, 'dispose');
      expect(opened.last.calls, ['speed ${ListeningAudio.slowSpeed}', 'seek 0', 'play']);

      // Hết đoạn: nút phát hiện lại.
      opened.last.value = opened.last.value.copyWith(isPlaying: false, isCompleted: true);
      expect(audio.status, ListeningAudioStatus.idle);
      audio.dispose();
    });

    test('không mở được thì báo lỗi, bấm lại thì mở lại', () async {
      var opens = 0;
      final audio = ListeningAudio(open: (url) => _FakeController(url, fail: ++opens == 1));
      const url = 'http://x/missing.mp3';

      await audio.play(url);
      expect(audio.failedOn(url), isTrue);
      expect(audio.isActive(url), isFalse);

      await audio.play(url);
      expect(opens, 2);
      expect(audio.isActive(url), isTrue);
      audio.dispose();
    });
  });

  group('lượt nghe', () {
    test('chuẩn bị → trả lời → nộp; nộp lỗi thì giữ bài và giữ lượt', () async {
      final server = _Server();
      var attempts = 0;
      final provider = ListeningSessionProvider(newAttempt: () => 'att-${++attempts}');

      await http.runWithClient(() async {
        await provider.start(_track);
        expect(provider.phase, ListeningPhase.prepare);
        expect(await provider.submit(), contains('chưa trả lời'));

        provider.begin();
        provider.pick(0);
        provider.pick(1); // Đổi ý trước khi nộp.
        provider.next();
        provider.pick(0);
        expect(provider.answered, [true, true, false, false]);

        server.failSubmit = true;
        expect(await provider.submit(), isNotNull);
        expect(provider.phase, ListeningPhase.questions);
        expect(provider.answers, {'q1': 1, 'q2': 0});

        server.failSubmit = false;
        expect(await provider.submit(), isNull);
      }, () => server.client);

      expect(provider.phase, ListeningPhase.result);
      expect(provider.result?.correctCount, 1);
      expect(server.submissions.single['attempt_id'], 'att-1', reason: 'nộp lại sau lỗi vẫn là lượt cũ');
      provider.dispose();
    });

    test('nhảy thẳng tới một câu bất kỳ rồi quay lại, câu đã trả lời vẫn còn', () async {
      final server = _Server();
      final provider = ListeningSessionProvider(newAttempt: () => 'att');

      await http.runWithClient(() async {
        await provider.start(_track);
        provider.begin();
        provider.pick(1);
        provider.goTo(3);
        expect(provider.index, 3);
        provider.pick(0);
        provider.goTo(0);
        expect(provider.index, 0);
        expect(provider.answered, [true, false, false, true]);

        provider.goTo(9);
        expect(provider.index, 0, reason: 'không có câu 10 thì đứng yên');
      }, () => server.client);
      provider.dispose();
    });

    test('danh sách giữ theo quyển; tải lại không xoá danh sách đang hiện', () async {
      final server = _Server();
      final provider = ListeningProvider();
      await http.runWithClient(() async {
        await provider.load('starter');
        expect(provider.tracksOf('starter').valueOrNull, hasLength(2));
        await provider.load('starter');
        expect(server.books, ['starter'], reason: 'đã có thì không tải lại');
        final reload = provider.load('starter', force: true);
        expect(provider.tracksOf('starter').hasData, isTrue);
        await reload;
        expect(provider.tracksOf('elementary1').hasData, isFalse);
      }, () => server.client);
      provider.clear();
      expect(provider.tracksOf('starter').hasData, isFalse);
    });
  });

  group('màn hình', () {
    testWidgets('danh sách gom theo chủ đề, lọc theo chủ đề, đổi quyển', (tester) async {
      final server = _Server();
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(const ListeningListScreen()));
        await _settle(tester);

        expect(find.text('Món ăn yêu thích'), findsOneWidget);
        expect(find.text('Hỏi giá ở cửa hàng'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Mua sắm'));
        await _settle(tester);
        expect(find.text('Món ăn yêu thích'), findsNothing);
        expect(find.text('Hỏi giá ở cửa hàng'), findsOneWidget);

        await tester.tap(find.text('Sơ cấp 1'));
        await _settle(tester);
        expect(server.books, ['starter', 'elementary1']);
        expect(find.text('Chưa có bài nghe Sơ cấp 1'), findsOneWidget);
      }, () => server.client);
    });

    for (final (width, scale) in [(320.0, 1.0), (360.0, 2.0)]) {
      testWidgets('cả lượt nghe dựng được ở bề rộng $width, chữ ×$scale', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final server = _Server();

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(
            const ListeningSessionScreen(trackId: _track),
            textScaler: TextScaler.linear(scale),
          ));
          await _settle(tester);
          expect(find.text('Món ăn yêu thích'), findsOneWidget);
          expect(find.text('魚'), findsOneWidget);

          await tester.tap(find.text('Bắt đầu nghe'));
          await _settle(tester);
          expect(find.text('Đề câu 1'), findsOneWidget);
          expect(find.text('Nghe đoạn 1'), findsOneWidget);

          for (var n = 1; n <= 4; n++) {
            if (n == 4) expect(find.text('Nghe đoạn 2'), findsOneWidget, reason: 'câu 4 hỏi đoạn thứ hai');
            final first = find.bySemanticsLabel(RegExp('^Phương án 1 trên')).first;
            await tester.ensureVisible(first);
            await tester.pump();
            await tester.tap(first);
            await tester.pump();
            final next = find.text(n == 4 ? 'Nộp bài' : 'Câu tiếp');
            await tester.ensureVisible(next);
            await tester.tap(next);
            await _settle(tester);
          }

          expect(find.text('4/4 câu đúng'), findsOneWidget);
          expect(find.text('+10 XP'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Đoạn 2'), 300, scrollable: find.byType(Scrollable).first);
          expect(find.text('いらっしゃいませ。'), findsWidgets);
          expect(tester.takeException(), isNull);
        }, () => server.client);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  });
}
