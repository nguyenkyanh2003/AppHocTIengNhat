import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_content_type.dart';
import 'package:apphoctiengnnhat/features/admin/providers/admin_content_provider.dart';
import 'package:apphoctiengnnhat/features/admin/services/admin_service.dart';
import 'package:apphoctiengnnhat/features/admin/widgets/admin_content_editor.dart';

const _first = {'sentence': '春になると、桜が咲きます。', 'meaning': 'Đến mùa xuân là hoa anh đào nở.', 'audio_url': '/a1.mp3'};
const _second = {'sentence': '右へ曲がると、郵便局があります。', 'meaning': 'Rẽ phải là có bưu điện.', 'audio_url': '/a2.mp3'};
const _third = {'sentence': 'このボタンを押すと、お釣りが出ます。', 'meaning': 'Bấm nút này thì tiền thừa sẽ ra.'};

const JsonObject _grammar = {
  '_id': 'g1',
  'title': '〜と',
  'structure': 'V-る + と',
  'meaning': 'hễ … thì',
  'level': 'N4',
  'examples': [_first, _second, _third],
};

/// Giữ lại document mà form gửi lên.
class _RecordingService extends AdminService {
  JsonObject? sent;

  @override
  Future<Paged<JsonObject>> content(
    AdminContentType type, {
    int page = 1,
    int limit = AdminService.contentPageSize,
    String? search,
    String? level,
  }) async =>
      const Paged(items: [], page: 1, limit: 50, total: 0, totalPages: 0);

  @override
  Future<void> updateContent(AdminContentType type, String id, JsonObject document) async => sent = document;

  @override
  Future<void> createContent(AdminContentType type, JsonObject document) async => sent = document;
}

void main() {
  /// Mở form của [_grammar], chạy [edit] rồi bấm [button]; trả document đã gửi.
  Future<JsonObject> submit(
    WidgetTester tester, {
    bool duplicate = false,
    required String button,
    Future<void> Function()? edit,
  }) async {
    final service = _RecordingService();
    final provider = AdminContentProvider(service: service);
    addTearDown(provider.dispose);
    await provider.selectType(AdminContentType.grammar);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAdminContentEditor(context, item: _grammar, duplicate: duplicate),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await edit?.call();
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
    return service.sent!;
  }

  // Server ghi đè cả mảng `examples`, nên form chỉ sửa ví dụ đầu vẫn phải gửi đủ.
  testWidgets('sửa trường khác của ngữ pháp vẫn giữ đủ các ví dụ', (tester) async {
    final sent = await submit(
      tester,
      button: 'Lưu',
      edit: () => tester.enterText(find.widgetWithText(TextFormField, 'Ý nghĩa'), 'cứ … là'),
    );

    expect(sent['meaning'], 'cứ … là');
    expect(sent['examples'], [_first, _second, _third]);
  });

  testWidgets('sửa câu ví dụ đầu: câu sau giữ nguyên, bỏ tệp đọc của câu cũ', (tester) async {
    final sent = await submit(
      tester,
      button: 'Lưu',
      edit: () => tester.enterText(find.widgetWithText(TextFormField, 'Câu ví dụ').first, '夏になると、暑くなります。'),
    );

    expect(sent['examples'], [
      {'sentence': '夏になると、暑くなります。', 'meaning': _first['meaning']},
      _second,
      _third,
    ]);
  });

  testWidgets('nhân bản ngữ pháp chép đủ các ví dụ', (tester) async {
    final sent = await submit(tester, duplicate: true, button: 'Tạo');

    expect(sent['title'], '〜と (bản sao)');
    expect(sent['examples'], [_first, _second, _third]);
  });
}
