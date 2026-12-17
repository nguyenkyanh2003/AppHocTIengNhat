import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_exercise.dart';
import 'package:apphoctiengnnhat/features/admin/providers/admin_exercises_provider.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_exercise_editor_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_exercise_list_screen.dart';
import 'package:apphoctiengnnhat/features/admin/services/admin_service.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';

const _question = {
  '_id': 'q1',
  'content': '「猫」 nghĩa là gì?',
  'explanation': 'ねこ là con mèo.',
  'answers': [
    {'_id': 'a1', 'content': 'con mèo', 'is_correct': true},
    {'_id': 'a2', 'content': 'con chó', 'is_correct': false},
    {'_id': 'a3', 'content': 'con chim', 'is_correct': false},
  ],
};

final _exercise = AdminExercise.fromJson(const {
  '_id': 'e1',
  'title': 'Nghĩa của từ',
  'type': 'Từ vựng',
  'level': 'N5',
  'time_limit': 10,
  'pass_score': 60,
  'is_active': true,
  'lesson_id': {'_id': 'l1', 'title': 'Đi siêu thị', 'level': 'N5'},
  'questions': [_question],
});

class _FakeService extends AdminService {
  final calls = <String>[];
  final drafts = <Map<String, dynamic>>[];
  Object? writeError;

  @override
  Future<Paged<AdminExercise>> exercises({
    int page = 1,
    String? search,
    String? level,
    String? type,
    AdminExerciseFilter filter = AdminExerciseFilter.all,
  }) async {
    calls.add('list search=$search level=$level type=$type status=${filter.status}');
    return Paged(items: [_exercise], page: 1, limit: 20, total: 120, totalPages: 1);
  }

  @override
  Future<AdminExercise> exercise(String id) async => _exercise;

  @override
  Future<List<Lesson>> lessonOptions() async => [
        Lesson.fromJson(const {'_id': 'l1', 'title': 'Đi siêu thị', 'level': 'N5', 'order': 1}),
        Lesson.fromJson(const {'_id': 'l2', 'title': 'Đi khám bệnh', 'level': 'N4', 'order': 2}),
      ];

  @override
  Future<void> createExercise(ExerciseDraft draft) async => _write('create', draft);

  @override
  Future<void> updateExercise(String id, ExerciseDraft draft) async => _write('update $id', draft);

  @override
  Future<void> setExerciseActive(String id, {required bool active}) async => _write('active $id $active');

  @override
  Future<void> deleteExercise(String id) async => _write('delete $id');

  void _write(String call, [ExerciseDraft? draft]) {
    calls.add(call);
    if (writeError != null) throw writeError!;
    if (draft != null) drafts.add(draft.toJson());
  }
}

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  /// Dựng danh sách và trang soạn trên cùng router như trong app.
  Future<void> pump(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/admin/exercises', builder: (_, __) => AdminExerciseListScreen(service: service)),
        GoRoute(path: '/admin/exercises/new', builder: (_, __) => AdminExerciseEditorScreen(service: service)),
        GoRoute(
          path: '/admin/exercises/:id',
          builder: (_, state) => AdminExerciseEditorScreen(exerciseId: state.pathParameters['id'], service: service),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  test('danh sách: tìm và mọi bộ lọc đi thẳng xuống API', () async {
    final provider = AdminExercisesProvider(service: service);
    addTearDown(provider.dispose);

    await provider.load();
    await provider.searchExercises('từ');
    await provider.selectLevel('N5');
    await provider.selectType('Từ vựng');
    await provider.selectFilter(AdminExerciseFilter.hidden);

    expect(service.calls.last, 'list search=từ level=N5 type=Từ vựng status=hidden');
    expect(provider.total, 120);
  });

  testWidgets('ẩn bài từ menu; xoá thì hỏi lại và hiện lý do server từ chối', (tester) async {
    await pump(tester, '/admin/exercises');
    expect(find.text('Đang hiện 1 / 120 mục'), findsOneWidget);

    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Ẩn với người học');
    expect(service.calls, contains('active e1 false'));
    expect(find.text('Đã ẩn bài tập.'), findsOneWidget);

    service.writeError = ApiException('Đã có người nộp bài này.');
    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Xoá');
    expect(service.calls, isNot(contains('delete e1')));
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
    await tester.pumpAndSettle();
    expect(service.calls, contains('delete e1'));
    // Snackbar trước còn trên màn thì cái sau xếp hàng.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Đã có người nộp bài này.'), findsOneWidget);
  });

  testWidgets('sửa: giữ _id của câu và đáp án cũ, lưu xong về danh sách đã tải lại', (tester) async {
    await pump(tester, '/admin/exercises');
    await tapText(tester, 'Nghĩa của từ');
    expect(find.text('Sửa bài tập'), findsOneWidget);

    await tester.tap(find.textContaining('Câu 1 ·'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'con chó'), 'con thỏ');
    await tester.tap(find.byTooltip('Bỏ đáp án 3'));
    await tester.pumpAndSettle();
    final before = service.calls.length;
    await tapText(tester, 'Lưu bài tập');

    expect(service.drafts.single['questions'], [
      {
        '_id': 'q1',
        'content': '「猫」 nghĩa là gì?',
        'explanation': 'ねこ là con mèo.',
        'answers': [
          {'_id': 'a1', 'content': 'con mèo', 'is_correct': true},
          {'_id': 'a2', 'content': 'con thỏ', 'is_correct': false},
        ],
      },
    ]);
    expect(service.calls.sublist(before), ['update e1', startsWith('list ')]);
    expect(find.text('Quản lý bài tập'), findsOneWidget);
    expect(find.text('Đã lưu bài tập.'), findsOneWidget);
  });

  testWidgets('tạo mới: chỉ ra câu còn thiếu gì, chọn bài học thì cấp độ đi theo', (tester) async {
    await pump(tester, '/admin/exercises/new');
    await tapText(tester, 'Lưu bài tập');
    expect(find.text('Bài tập cần ít nhất một câu hỏi.'), findsOneWidget);
    expect(find.text('Vui lòng chọn bài học'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Tên bài tập'), 'Trợ từ');
    await tester.tap(find.text('Bài học'));
    await tester.pumpAndSettle();
    await tapText(tester, 'N4 · Đi khám bệnh');
    await tapText(tester, 'Thêm câu hỏi');
    await tester.enterText(find.widgetWithText(TextField, 'Câu hỏi').first, 'Chọn trợ từ đúng');
    for (final (index, text) in ['は', 'が', 'は', 'を'].indexed) {
      await tester.enterText(find.widgetWithText(TextField, 'Đáp án ${index + 1}'), text);
    }
    await tapText(tester, 'Lưu bài tập');
    expect(find.text('Câu 1: Hai đáp án trùng nhau.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Đáp án 3'), 'に');
    await tapText(tester, 'Lưu bài tập');
    expect(find.text('Câu 1: Chưa chọn đáp án đúng.'), findsOneWidget);
    expect(service.drafts, isEmpty);

    await tester.tap(find.byWidgetPredicate((widget) => widget is Radio).at(1));
    await tester.pumpAndSettle();
    await tapText(tester, 'Lưu bài tập');

    final sent = service.drafts.single;
    expect((sent['lesson_id'], sent['level'], sent['title']), ('l2', 'N4', 'Trợ từ'));
    final question = (sent['questions'] as List).single as Map;
    expect(question.containsKey('_id'), isFalse);
    expect([for (final answer in question['answers'] as List) (answer as Map)['is_correct']], [false, true, false, false]);
  });

  testWidgets('lưu lỗi thì ở lại trang, giữ nội dung và hiện lý do', (tester) async {
    service.writeError = ApiException('Bài học này đã có bài tập cùng tên.');
    await pump(tester, '/admin/exercises/e1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Tên bài tập'), 'Tên trùng');
    await tapText(tester, 'Lưu bài tập');

    expect(find.text('Bài học này đã có bài tập cùng tên.'), findsOneWidget);
    expect(find.text('Tên trùng'), findsOneWidget);
  });

  testWidgets('rời trang: chưa sửa gì thì đi luôn, đã sửa thì hỏi lại', (tester) async {
    await pump(tester, '/admin/exercises');
    await tapText(tester, 'Nghĩa của từ');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Quản lý bài tập'), findsOneWidget);

    await tapText(tester, 'Nghĩa của từ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Tên bài tập'), 'Đổi tên');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
    await tapText(tester, 'Huỷ');
    expect(find.text('Đổi tên'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.text('Quản lý bài tập'), findsOneWidget);
    expect(service.drafts, isEmpty);
  });
}
