import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_content_type.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_content_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/services/admin_service.dart';

const _words = [
  {'_id': 'v1', 'word': '学校', 'hiragana': 'がっこう', 'meaning': 'trường học', 'level': 'N5'},
  {'_id': 'v2', 'word': '先生', 'hiragana': 'せんせい', 'meaning': 'giáo viên', 'level': 'N5'},
  {'_id': 'v3', 'word': '学生', 'hiragana': 'がくせい', 'meaning': 'học sinh', 'level': 'N5'},
];

/// Kho ba từ, mỗi trang một từ; tìm theo nghĩa như server.
class _FakeAdminService extends AdminService {
  @override
  Future<Paged<JsonObject>> content(
    AdminContentType type, {
    int page = 1,
    int limit = AdminService.contentPageSize,
    String? search,
    String? level,
  }) async {
    final found = [for (final word in _words) if (word['meaning']!.contains(search ?? '')) word];
    return Paged(
      items: [found[page - 1]],
      page: page,
      limit: 1,
      total: found.length,
      totalPages: found.length,
    );
  }
}

/// Hộp "Lưu tệp" giả: luôn chọn [path].
class _SaveTo extends FilePicker {
  _SaveTo(this.path);

  final String path;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async =>
      path;
}

void main() {
  /// Mở màn, tìm [search] (nếu có) rồi xuất; trả các dòng của tệp, kể cả dòng tiêu đề.
  Future<List<String>> export(WidgetTester tester, {String? search, required String message}) async {
    final folder = Directory.systemTemp.createTempSync('xuat_csv');
    addTearDown(() {
      try {
        folder.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows có lúc còn giữ tệp vừa ghi; thư mục tạm, hệ điều hành tự dọn.
      }
    });
    final file = File('${folder.path}/tu_vung.csv');
    FilePicker.platform = _SaveTo(file.path);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: AdminContentManagementScreen(service: _FakeAdminService()),
    ));
    await tester.pumpAndSettle();
    if (search != null) {
      await tester.enterText(find.byType(TextField), search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    // Ghi tệp là I/O thật: nhường thời gian thật cho nó rồi dựng lại khung, tới
    // khi lời báo "đã xuất" hiện (tức là ghi xong). Chạy chung cả bộ test thì máy
    // bận, ghi chậm hơn lúc chạy riêng, nên chờ theo kết quả chứ không theo giờ.
    final done = find.text(message);
    await tester.tap(find.byTooltip('Xuất CSV'));
    for (var waited = 0; waited < 250 && done.evaluate().isEmpty; waited++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(done, findsOneWidget);
    return const LineSplitter().convert(utf8.decode(file.readAsBytesSync()).trim());
  }

  testWidgets('xuất CSV gồm mọi mục khớp bộ lọc, kể cả trang chưa tải trên màn', (tester) async {
    final rows = await export(tester, message: 'Đã xuất 3 dòng dữ liệu.');

    expect(rows, hasLength(4), reason: 'dòng tiêu đề + cả ba từ');
    expect(rows.last, contains('学生'));
  });

  testWidgets('đang tìm thì chỉ xuất kết quả tìm', (tester) async {
    final rows = await export(tester, search: 'giáo viên', message: 'Đã xuất 1 dòng dữ liệu.');

    expect(rows, hasLength(2));
    expect(rows.last, contains('先生'));
  });
}
