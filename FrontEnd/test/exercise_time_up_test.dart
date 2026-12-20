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

import 'package:apphoctiengnnhat/app/app_providers.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_detail_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/widgets/exercise_question_card.dart';

const _id = '507f1f77bcf86cd799439011';

Map<String, dynamic> _question(int n) => {
      '_id': 'q$n',
      'content': 'Câu $n',
      'answers': [
        {'_id': 'q$n-a', 'content': 'Đáp án A'},
        {'_id': 'q$n-b', 'content': 'Đáp án B'},
      ],
    };

/// Bài một phút, hai câu; ghi lại mọi lần nộp và mọi lần đọc XP.
class _Backend {
  bool failFirst = false;
  final submissions = <Map<String, dynamic>>[];
  var streakReads = 0;

  http.Client get client => MockClient((request) async {
        final path = request.url.path;
        Object body = const {};
        if (path.endsWith('/streak/my-streak')) streakReads++;
        if (request.method == 'POST' && path.endsWith('/exercise/submit/$_id')) {
          submissions.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (failFirst && submissions.length == 1) return http.Response('{}', 503);
          body = {
            'data': {'_id': 'r1', 'exercise_id': _id, 'score': 0, 'total_questions': 2},
          };
        } else if (path.endsWith('/exercise/$_id')) {
          body = {
            'data': {
              '_id': _id,
              'title': 'Bài có giới hạn giờ',
              'type': 'Từ vựng',
              'level': 'N5',
              'time_limit': 1,
              'questions': [_question(1), _question(2)],
            },
          };
        }
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: const {'content-type': 'application/json; charset=utf-8'});
      });
}

Widget _app() => MultiProvider(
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
        routerConfig: GoRouter(routes: [
          GoRoute(path: '/', builder: (context, state) => const ExerciseDetailScreen(exerciseId: _id)),
          GoRoute(path: '/exercise/result/:id', builder: (context, state) => const Text('Trang kết quả')),
        ]),
      ),
    );

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> beginExam(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu làm bài'));
    await tester.pumpAndSettle();
  }

  testWidgets('đồng hồ không dựng lại thẻ câu hỏi, hết giờ bỏ trống cho bắt đầu lại', (tester) async {
    final backend = _Backend();
    await http.runWithClient(() async {
      await beginExam(tester);
      final card = tester.widget<ExerciseQuestionCard>(find.byType(ExerciseQuestionCard));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:02'), findsOneWidget);
      expect(tester.widget<ExerciseQuestionCard>(find.byType(ExerciseQuestionCard)), same(card));
      await tester.pump(const Duration(seconds: 58));
      await tester.pumpAndSettle();
      expect(find.text('Bắt đầu làm bài'), findsOneWidget);
      expect(backend.submissions, isEmpty);
    }, () => backend.client);
  });

  testWidgets('hết giờ lúc đang xác nhận, mất mạng rồi nộp lại giữ đúng lượt và đáp án', (tester) async {
    final backend = _Backend()..failFirst = true;
    await http.runWithClient(() async {
      await beginExam(tester);
      await tester.tap(find.text('Đáp án A'));
      await tester.pump();
      await tester.tap(find.text('Câu tiếp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nộp bài'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa hoàn thành'), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Chưa hoàn thành'), findsNothing);
      expect(backend.submissions, hasLength(1));
      expect(backend.submissions.first['timeSpent'], 60);
      expect(tester.widget<ExerciseQuestionCard>(find.byType(ExerciseQuestionCard)).readOnly, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nộp lại'));
      await tester.pumpAndSettle();
      expect(backend.submissions, hasLength(2));
      expect(backend.submissions.last, backend.submissions.first);
      expect(find.text('Trang kết quả'), findsOneWidget);
    }, () => backend.client);
  });

  testWidgets('hết giờ thì nộp ngay một lần, không hỏi "nộp không?" mỗi giây', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = _Backend();

    await http.runWithClient(() async {
      await tester.pumpWidget(_app());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Giới hạn giờ chỉ có ở chế độ Thi; Luyện là mặc định.
      await tester.tap(find.text('Thi'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu làm bài'));
      await tester.pump();
      // Server không nhận bài rỗng, nên trả lời câu 1 rồi để hết giờ.
      await tester.tap(find.text('Đáp án A'));
      await tester.pump();

      // Một câu chưa trả lời; thời gian trôi quá giới hạn 1 phút vài giây.
      for (var second = 0; second < 64; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump(const Duration(milliseconds: 300));
    }, () => backend.client);

    expect(find.text('Chưa hoàn thành'), findsNothing, reason: 'hết giờ không còn gì để hỏi');
    expect(backend.submissions, hasLength(1));
    expect(find.text('Trang kết quả'), findsOneWidget);
    expect(backend.streakReads, 1, reason: 'nộp xong thì XP trên trang chủ, hồ sơ được làm mới');
  });

  testWidgets('chưa trả lời câu nào mà bấm nộp: không hỏi "nộp không?", báo ngay vì sao chưa nộp', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = _Backend();

    await http.runWithClient(() async {
      await tester.pumpWidget(_app());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Giới hạn giờ chỉ có ở chế độ Thi; Luyện là mặc định.
      await tester.tap(find.text('Thi'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu làm bài'));
      await tester.pump();
      await tester.tap(find.text('Câu tiếp'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Nộp bài'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Bạn chưa trả lời câu nào nên bài chưa được nộp.'), findsOneWidget);
      for (var second = 0; second < 3; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }, () => backend.client);

    expect(find.text('Chưa hoàn thành'), findsNothing);
    expect(backend.submissions, isEmpty);
    expect(find.text('00:03'), findsOneWidget, reason: 'bài chưa nộp thì đồng hồ vẫn chạy để làm tiếp');
  });
}
