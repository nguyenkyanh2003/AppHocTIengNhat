import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_content_type.dart';
import 'package:apphoctiengnnhat/features/admin/providers/admin_content_provider.dart';
import 'package:apphoctiengnnhat/features/admin/services/admin_service.dart';
import 'package:apphoctiengnnhat/features/admin/widgets/admin_content_editor.dart';
import 'package:apphoctiengnnhat/features/admin/widgets/admin_filters.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_content_management_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';

final _lesson = Lesson.fromJson(const {'_id': 'l1', 'title': 'Đi siêu thị', 'level': 'N5', 'order': 1});

/// Ghi lại truy vấn danh sách và document mà form gửi lên.
class _FakeService extends AdminService {
  final queries = <String>[];
  final saved = <JsonObject>[];
  Object? saveError;
  JsonObject detail = const {};
  Object? detailError;

  @override
  Future<Paged<JsonObject>> content(
    AdminContentType type, {
    int page = 1,
    int limit = AdminService.contentPageSize,
    String? search,
    String? level,
  }) async {
    queries.add('${type.name} search=$search level=$level');
    return const Paged(
      items: [
        {'_id': 'v1', 'word': '猫', 'hiragana': 'ねこ', 'meaning': 'con mèo', 'level': 'N5'},
      ],
      page: 1,
      limit: 50,
      total: 230,
      totalPages: 1,
    );
  }

  @override
  Future<JsonObject> contentDetail(AdminContentType type, String id) async {
    if (detailError != null) throw detailError!;
    return detail;
  }

  @override
  Future<List<Lesson>> lessonOptions() async => [_lesson];

  @override
  Future<void> createContent(AdminContentType type, JsonObject document) async => _save(document);

  @override
  Future<void> updateContent(AdminContentType type, String id, JsonObject document) async => _save(document);

  void _save(JsonObject document) {
    if (saveError != null) throw saveError!;
    saved.add(document);
  }
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  /// Mở form của [item] (hoặc form trống) với loại [type].
  Future<void> open(WidgetTester tester, AdminContentType type, [JsonObject? item]) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = AdminContentProvider(service: service);
    addTearDown(provider.dispose);
    await provider.selectType(type);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAdminContentEditor(context, item: item),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String button) async {
    await tester.tap(find.widgetWithText(FilledButton, button));
    await tester.pumpAndSettle();
  }

  testWidgets('thêm từ vựng: không bắt buộc bài học, ô trống không gửi lên', (tester) async {
    await open(tester, AdminContentType.vocabulary);
    await tester.enterText(_field('Từ vựng'), ' 犬 ');
    await tester.enterText(_field('Cách đọc'), 'いぬ');
    await tester.enterText(_field('Nghĩa'), 'con chó');
    await submit(tester, 'Tạo');

    expect(service.saved.single, {
      'level': 'N5',
      'word': '犬',
      'hiragana': 'いぬ',
      'meaning': 'con chó',
      'examples': <Object>[],
    });
    expect(find.text('Đã tạo nội dung mới.'), findsOneWidget);
  });

  testWidgets('chọn bài học từ danh sách thay vì gõ ID', (tester) async {
    await open(tester, AdminContentType.vocabulary, const {
      '_id': 'v1', 'word': '猫', 'hiragana': 'ねこ', 'meaning': 'con mèo', 'level': 'N5', //
    });
    await tester.tap(find.text('Không thuộc bài nào'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('N5 · Đi siêu thị').last);
    await tester.pumpAndSettle();
    await submit(tester, 'Lưu');

    expect(service.saved.single['lesson'], 'l1');
  });

  testWidgets('sửa: xoá trắng ô và gỡ bài học thì gửi giá trị rỗng lên để xoá thật', (tester) async {
    await open(tester, AdminContentType.grammar, const {
      '_id': 'g1',
      'title': '〜たい',
      'structure': 'V-ます + たい',
      'meaning': 'muốn',
      'usage': 'Nói mong muốn của mình',
      'level': 'N5',
      'lesson_id': {'_id': 'l1', 'title': 'Đi siêu thị'},
    });
    await tester.enterText(_field('Cách dùng'), '');
    await tester.tap(find.text('N5 · Đi siêu thị'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Không thuộc bài nào').last);
    await tester.pumpAndSettle();
    await submit(tester, 'Lưu');

    expect(service.saved.single['usage'], '');
    expect(service.saved.single, containsPair('lessonID', null));
  });

  testWidgets('thêm và bỏ ví dụ; dòng để trống hoàn toàn không gửi, dòng thiếu nghĩa thì chặn', (tester) async {
    await open(tester, AdminContentType.kanji, const {
      '_id': 'k1',
      'character': '学',
      'meaning': 'học',
      'level': 'N5',
      'examples': [
        {'word': '学校', 'hiragana': 'がっこう', 'meaning': 'trường học'},
      ],
    });
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Thêm ví dụ'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Ví dụ (3/20)'), findsOneWidget);
    await tester.enterText(_field('Từ ví dụ').at(1), '学生');
    await submit(tester, 'Lưu');
    expect(service.saved, isEmpty);
    expect(find.text('Vui lòng nhập'), findsNWidgets(2), reason: 'cách đọc và nghĩa của đúng dòng đang nhập dở');

    await tester.enterText(_field('Cách đọc từ ví dụ').at(1), 'がくせい');
    await tester.enterText(_field('Nghĩa từ ví dụ').at(1), 'học sinh');
    await tester.tap(find.byTooltip('Bỏ ví dụ 1'));
    await tester.pumpAndSettle();
    await submit(tester, 'Lưu');

    expect(service.saved.single['examples'], [
      {'word': '学生', 'hiragana': 'がくせい', 'meaning': 'học sinh'},
    ]);
  });

  testWidgets('server từ chối: giữ hộp thoại cùng nội dung đã nhập và hiện lỗi', (tester) async {
    service.saveError = ApiException('Kanji này đã có.');
    await open(tester, AdminContentType.kanji);
    await tester.enterText(_field('Ký tự Kanji'), '学');
    await tester.enterText(_field('Nghĩa'), 'học');
    await submit(tester, 'Tạo');

    expect(find.text('Kanji này đã có.'), findsOneWidget);
    expect(find.text('学'), findsOneWidget);
  });

  testWidgets('sửa bài học: tải bản đầy đủ trước, vì danh sách không kèm nội dung HTML', (tester) async {
    service.detail = const {
      '_id': 'b1', 'title': 'Đi tàu', 'level': 'N4', 'order': 3, 'content_html': '<p>Nội dung</p>', //
    };
    await open(tester, AdminContentType.lessons, const {'_id': 'b1', 'title': 'Đi tàu', 'level': 'N4', 'order': 3});
    expect(find.text('<p>Nội dung</p>'), findsOneWidget);

    await tester.enterText(_field('Thứ tự'), '0');
    await submit(tester, 'Lưu');
    expect(service.saved, isEmpty, reason: 'thứ tự bắt đầu từ 1');

    await tester.enterText(_field('Thứ tự'), '4');
    await submit(tester, 'Lưu');
    expect(service.saved.single['content_html'], '<p>Nội dung</p>');
    expect(service.saved.single['order'], 4);
  });

  testWidgets('không tải được bài học thì báo lỗi, không mở form thiếu nội dung', (tester) async {
    service.detailError = ApiException('Không tải được bài học.');
    await open(tester, AdminContentType.lessons, const {'_id': 'b1', 'title': 'Đi tàu', 'level': 'N4', 'order': 3});

    expect(find.text('Không tải được bài học.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('tìm và lọc cấp độ chạy trên server; đổi loại thì bỏ cả hai', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: AdminContentManagementScreen(service: service),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Đang hiện 1 / 230 mục'), findsOneWidget);

    // Gõ liền tay chỉ gửi một lần, sau khi ngừng gõ.
    await tester.enterText(find.byType(TextField), 'm');
    await tester.enterText(find.byType(TextField), 'mèo');
    await tester.pump(AdminSearchField.debounce);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'N4'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kanji'));
    await tester.pumpAndSettle();

    expect(service.queries, [
      'vocabulary search=null level=null',
      'vocabulary search=mèo level=null',
      'vocabulary search=mèo level=N4',
      'kanji search=null level=null',
    ]);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });
}
