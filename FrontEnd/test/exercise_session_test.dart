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

const _id = '507f1f77bcf86cd799439011';

Map<String, dynamic> _question(int n) => {
      '_id': 'q$n',
      'content': 'Câu hỏi số $n',
      'answers': [
        {'_id': 'q$n-a', 'content': 'Đáp án A'},
        {'_id': 'q$n-b', 'content': 'Đáp án B'},
      ],
    };

/// Đáp án A luôn đúng; câu 1 có lời giải, câu 2 không.
http.Client _client() => MockClient((request) async {
      Object body = const {};
      if (request.method == 'POST' && request.url.path.endsWith('/exercise/check/$_id')) {
        final sent = jsonDecode(request.body) as Map<String, dynamic>;
        final question = sent['question_id'] as String;
        body = {
          'data': {
            'question_id': question,
            'answer_id': sent['answer_id'],
            'is_correct': sent['answer_id'] == '$question-a',
            'correct_answer_id': '$question-a',
            'explanation': question == 'q1' ? 'Lời giải câu một' : null,
          },
        };
      } else if (request.url.path.endsWith('/exercise/$_id')) {
        body = {
          'data': {
            '_id': _id,
            'title': 'Bài luyện từ vựng',
            'type': 'Từ vựng',
            'level': 'N5',
            'time_limit': 0,
            'questions': [_question(1), _question(2)],
          },
        };
      }
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
          headers: const {'content-type': 'application/json; charset=utf-8'});
    });

Widget _app({TextScaler textScaler = TextScaler.noScaling}) => MultiProvider(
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
        routerConfig: GoRouter(routes: [
          GoRoute(
            path: '/exercise',
            builder: (context, state) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => context.push('/exercise/$_id'),
                  child: const Text('Danh sách bài tập'),
                ),
              ),
            ),
          ),
          GoRoute(
              path: '/exercise/$_id',
              builder: (context, state) => const ExerciseDetailScreen(exerciseId: _id)),
        ], initialLocation: '/exercise'),
      ),
    );

/// Mở bài từ danh sách (nên có đường quay lại), chọn chế độ rồi bấm bắt đầu.
Future<void> _start(
  WidgetTester tester, {
  TextScaler textScaler = TextScaler.noScaling,
  bool exam = false,
}) async {
  await tester.pumpWidget(_app(textScaler: textScaler));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Danh sách bài tập'));
  await tester.pumpAndSettle();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  if (exam) {
    await tester.ensureVisible(find.text('Thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thi'));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text('Bắt đầu làm bài'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Bắt đầu làm bài'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('chế độ Thi: đầu màn cho biết đang ở câu nào và đã trả lời bao nhiêu câu', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester, exam: true);
      expect(find.byIcon(Icons.timer_outlined), findsOneWidget, reason: 'Thi thì có đồng hồ');

      expect(find.text('Câu 1 / 2'), findsOneWidget);
      expect(find.text('Đã trả lời 0 / 2'), findsOneWidget);

      await tester.tap(find.text('Đáp án A'));
      await tester.pump();
      expect(find.text('Đã trả lời 1 / 2'), findsOneWidget);

      // Thi chưa chấm gì: đổi phương án tuỳ ý, không lộ đúng sai.
      await tester.tap(find.text('Đáp án B'));
      await tester.pump();
      expect(find.text('Đã trả lời 1 / 2'), findsOneWidget);
      expect(find.textContaining('Chưa đúng'), findsNothing);

      await tester.tap(find.text('Câu tiếp'));
      await tester.pumpAndSettle();
      expect(find.text('Câu 2 / 2'), findsOneWidget);
    }, _client);
  });

  testWidgets('chế độ Luyện là mặc định: chọn là biết đúng sai, thấy đáp án đúng và lời giải', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester);
      expect(find.byIcon(Icons.timer_outlined), findsNothing, reason: 'Luyện không tính giờ');
      expect(find.text('Đúng 0 / 0'), findsOneWidget);

      await tester.tap(find.text('Đáp án B'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đúng — đáp án là “Đáp án A”'), findsOneWidget);
      expect(find.text('Lời giải câu một'), findsOneWidget);
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.text('Đúng 0 / 1'), findsOneWidget);

      // Câu đã chấm thì khoá: chọn lại không đổi gì, lần nộp cuối chấm đúng lần chọn đầu.
      await tester.tap(find.text('Đáp án A'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đúng — đáp án là “Đáp án A”'), findsOneWidget);
      expect(find.text('Đúng 0 / 1'), findsOneWidget);

      await tester.tap(find.text('Câu tiếp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đáp án A'));
      await tester.pumpAndSettle();
      expect(find.text('Đúng rồi'), findsOneWidget);
      expect(find.text('Đúng 1 / 2'), findsOneWidget);
    }, _client);
  });

  testWidgets('chạm ô câu ở đầu màn thì nhảy thẳng tới câu đó', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester);

      await tester.tap(find.bySemanticsLabel('Mở câu 2, chưa trả lời'));
      await tester.pumpAndSettle();
      expect(find.text('Câu hỏi số 2'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Mở câu 1, chưa trả lời'));
      await tester.pumpAndSettle();
      expect(find.text('Câu hỏi số 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, _client);
  });

  testWidgets('rời bài đang làm thì hỏi lại, và "Làm tiếp" giữ nguyên bài làm', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester);
      await tester.tap(find.text('Đáp án A'));
      await tester.pump();

      await tester.tap(find.byTooltip('Rời bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Thoát bài tập?'), findsOneWidget);
      expect(find.text('1 câu đã trả lời sẽ không được lưu.'), findsOneWidget);

      await tester.tap(find.text('Làm tiếp'));
      await tester.pumpAndSettle();
      expect(find.text('Câu hỏi số 1'), findsOneWidget);
      expect(find.text('Đúng 1 / 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Rời bài tập'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thoát'));
      await tester.pumpAndSettle();
      expect(find.text('Danh sách bài tập'), findsOneWidget);
    }, _client);
  });

  testWidgets('chưa trả lời câu nào thì rời bài không phải hỏi', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester);
      await tester.tap(find.byTooltip('Rời bài tập'));
      await tester.pumpAndSettle();

      expect(find.text('Thoát bài tập?'), findsNothing);
      expect(find.text('Danh sách bài tập'), findsOneWidget);
    }, _client);
  });

  testWidgets('phương án trả lời là một lựa chọn trong nhóm, không phải một vùng chạm trơ',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    await http.runWithClient(() async {
      await _start(tester);

      expect(find.bySemanticsLabel('Phương án 1 trên 2: Đáp án A'), findsOneWidget);
      expect(
        find.ancestor(of: find.text('Đáp án A'), matching: find.byType(InkWell)),
        findsOneWidget,
        reason: 'InkWell có vệt chạm, trạng thái trỏ chuột và tiêu điểm bàn phím',
      );
    }, _client);
    semantics.dispose();
  });

  testWidgets('màn làm bài không tràn ở bề rộng 320 khi phóng cỡ chữ gấp đôi', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await _start(tester, textScaler: const TextScaler.linear(2));
      // Chữ gấp đôi trên màn 320 thì phương án thứ hai nằm dưới mép: cuộn tới như người dùng.
      await tester.ensureVisible(find.text('Đáp án B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đáp án B'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lời giải câu một'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Câu tiếp'));
      await tester.pumpAndSettle();
    }, _client);

    expect(tester.takeException(), isNull);
  });
}
