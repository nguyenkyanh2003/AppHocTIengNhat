import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/core/utils/vnd.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_report.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_transaction.dart';
import 'package:apphoctiengnnhat/features/admin/models/admin_user.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_report_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_transaction_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_user_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/services/admin_service.dart';
import 'package:apphoctiengnnhat/shared/models/user.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';

Paged<T> _page<T>(List<T> items) => Paged(items: items, page: 1, limit: 20, total: items.length, totalPages: 1);

/// Phiên đăng nhập của chính quản trị viên `me`.
class _SignedIn extends AuthProvider {
  @override
  User? get user =>
      User(id: 'me', username: 'admin', email: 'admin@example.invalid', role: 'admin', createdAt: DateTime(2026));
}

class _FakeService extends AdminService {
  final calls = <String>[];
  Object? writeError;
  String reportStatus = 'pending';
  String transactionStatus = 'pending';

  void _write(String call) {
    calls.add(call);
    if (writeError != null) throw writeError!;
  }

  @override
  Future<Paged<AdminUser>> users({int page = 1, String? search, AdminUserFilter filter = AdminUserFilter.all}) async =>
      _page([
        for (final (id, name) in [('me', 'Quản trị'), ('u1', 'Lê Lan')])
          AdminUser.fromJson({
            '_id': id,
            'TenDangNhap': id,
            'HoTen': name,
            'Email': '$id@example.invalid',
            'VaiTro': id == 'me' ? 'admin' : 'user',
            'TrinhDo': 'N5',
          }),
      ]);

  @override
  Future<AdminUserStats> userStats() async => const AdminUserStats(total: 2, admins: 1, active: 2, banned: 0);

  @override
  Future<AdminUser> updateUser(
    String id, {
    String? role,
    String? status,
    String? name,
    String? email,
    String? level,
  }) async {
    _write('user $id role=$role status=$status name=$name email=$email level=$level');
    return AdminUser.fromJson({'_id': id});
  }

  @override
  Future<void> resetPassword(String id, String newPassword) async => _write('password $id $newPassword');

  @override
  Future<Paged<AdminReport>> reports({int page = 1, String? status, String? type}) async => _page([
        AdminReport.fromJson({
          '_id': 'r1',
          'title': 'Sai nghĩa',
          'description': 'Từ 猫 ghi là con chó',
          'type': 'content',
          'status': reportStatus,
          'priority': 'medium',
          'createdAt': '2026-11-05T07:00:00.000Z',
        }),
      ]);

  @override
  Future<AdminReportStats> reportStats() async =>
      const AdminReportStats(total: 1, pending: 1, inProgress: 0, resolved: 0);

  @override
  Future<void> updateReport(String id, {required String status, String? response, String? priority}) async =>
      _write('report $id status=$status response=$response priority=$priority');

  @override
  Future<Paged<AdminTransaction>> transactions({int page = 1, String? status}) async => _page([
        AdminTransaction.fromJson({
          '_id': 't1',
          'user': {'HoTen': 'Lê Lan', 'Email': 'lan@example.invalid'},
          'type': 'SUBSCRIPTION',
          'package_id': 'premium',
          'amount': 790000,
          'status': transactionStatus,
          'payment_method': 'MOMO',
          'createdAt': '2026-11-05T07:00:00.000Z',
        }),
      ]);

  @override
  Future<AdminTransactionStats> transactionStats() async =>
      const AdminTransactionStats(total: 41, open: 3, revenue: 12790000);

  @override
  Future<void> updateTransactionStatus(String id, String status) async => _write('transaction $id $status');
}

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider?>(
      create: (_) => _SignedIn(),
      child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('người dùng', () {
    Future<void> menu(WidgetTester tester, int row) async {
      await pump(tester, AdminUserManagementScreen(service: service));
      await tap(tester, find.byTooltip('Thao tác').at(row));
    }

    testWidgets('không có thao tác tự nhốt mình trên chính tài khoản đang đăng nhập', (tester) async {
      await menu(tester, 0);

      expect(find.text('Sửa thông tin'), findsOneWidget);
      for (final blocked in ['Đặt lại mật khẩu', 'Hạ xuống người học', 'Khoá tài khoản', 'Xoá tài khoản']) {
        expect(find.text(blocked), findsNothing, reason: blocked);
      }
    });

    testWidgets('nâng quyền chỉ chạy sau khi xác nhận', (tester) async {
      await menu(tester, 1);
      await tap(tester, find.text('Nâng lên quản trị viên'));
      await tap(tester, find.text('Huỷ'));
      expect(service.calls, isEmpty);

      await tap(tester, find.byTooltip('Thao tác').at(1));
      await tap(tester, find.text('Nâng lên quản trị viên'));
      await tap(tester, find.widgetWithText(FilledButton, 'Nâng quyền'));
      expect(service.calls.single, startsWith('user u1 role=admin status=null'));
    });

    testWidgets('sửa thông tin; email trùng thì giữ form và hiện lỗi', (tester) async {
      service.writeError = ApiException('Email đã được dùng.');
      await menu(tester, 1);
      await tap(tester, find.text('Sửa thông tin'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Họ tên'), ' Lê Thị Lan ');
      await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
      expect(find.text('Email đã được dùng.'), findsOneWidget);

      service.writeError = null;
      await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
      expect(service.calls.last,
          'user u1 role=null status=null name=Lê Thị Lan email=u1@example.invalid level=N5');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('đặt lại mật khẩu: tối thiểu 8 ký tự', (tester) async {
      await menu(tester, 1);
      await tap(tester, find.text('Đặt lại mật khẩu'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu mới'), '1234567');
      await tap(tester, find.widgetWithText(FilledButton, 'Đặt lại'));
      expect(service.calls, isEmpty);

      await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu mới'), 'matkhau-moi');
      await tap(tester, find.widgetWithText(FilledButton, 'Đặt lại'));
      expect(service.calls, ['password u1 matkhau-moi']);
    });
  });

  group('báo cáo', () {
    testWidgets('bấm dòng của bảng thì đọc được mô tả và xử lý ngay', (tester) async {
      await pump(tester, AdminReportManagementScreen(service: service));
      expect(find.text('Từ 猫 ghi là con chó'), findsNothing);
      await tap(tester, find.text('Sai nghĩa'));
      expect(find.text('Từ 猫 ghi là con chó'), findsOneWidget);

      await tap(tester, find.text('Từ chối').last);
      expect(service.calls, ['report r1 status=rejected response=null priority=null']);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('đã đóng thì chỉ phản hồi thêm, mở lại hoặc xoá; phản hồi giữ nguyên trạng thái', (tester) async {
      service.reportStatus = 'rejected';
      await pump(tester, AdminReportManagementScreen(service: service));
      await tap(tester, find.text('Sai nghĩa'));
      expect(find.textContaining('Ưu tiên:'), findsNothing);
      expect(find.text('Đánh dấu xong'), findsNothing);
      expect(find.text('Mở lại'), findsOneWidget);

      await tap(tester, find.text('Phản hồi'));
      await tester.enterText(find.byType(TextField).last, 'Nghĩa đang đúng');
      await tap(tester, find.widgetWithText(FilledButton, 'Gửi'));
      expect(service.calls, ['report r1 status=rejected response=Nghĩa đang đúng priority=null']);
    });
  });

  group('giao dịch', () {
    testWidgets('số liệu đọc từ server, không đếm trên trang đang hiện', (tester) async {
      await pump(tester, AdminTransactionScreen(service: service));

      expect(find.text('41'), findsOneWidget);
      expect(find.text(formatVnd(12790000)), findsOneWidget);
      expect(find.text('Gói năm'), findsOneWidget, reason: 'tên gói thay cho mã gói');
    });

    testWidgets('xác nhận đã nhận tiền phải hỏi lại, nói rõ ai và bao nhiêu', (tester) async {
      await pump(tester, AdminTransactionScreen(service: service));
      await tap(tester, find.text('Gói năm'));
      await tap(tester, find.widgetWithText(FilledButton, 'Xác nhận'));
      expect(find.textContaining('Lê Lan · Gói năm · ${formatVnd(790000)}'), findsOneWidget);
      expect(service.calls, isEmpty);

      await tap(tester, find.widgetWithText(FilledButton, 'Xác nhận'));
      expect(service.calls, ['transaction t1 completed']);
    });

    testWidgets('giao dịch đã kết thúc thì không còn thao tác', (tester) async {
      service.transactionStatus = 'refunded';
      await pump(tester, AdminTransactionScreen(service: service));
      expect(find.byTooltip('Thao tác'), findsNothing);
    });
  });
}
