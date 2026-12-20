import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/services/auth_service.dart';
import 'package:apphoctiengnnhat/shared/models/user.dart';

User _user() => User(
      id: 'user-1',
      username: 'victim',
      email: 'victim@example.com',
      role: 'user',
      createdAt: DateTime(2026, 1, 1),
    );

/// Service giả: không chạm mạng, ghi lại mọi lời gọi.
class _FakeAuthService extends AuthService {
  final List<List<String>> changePasswordCalls = [];
  final List<List<String>> resetPasswordCalls = [];
  final List<String> deleteAccountCalls = [];
  final List<String> forgottenUsers = [];
  int logoutCalls = 0;
  int profileReads = 0;

  Object? changePasswordError;
  Object? resetPasswordError;
  Object? deleteAccountError;

  @override
  Future<void> deleteAccount({String? password, String? googleToken}) async {
    deleteAccountCalls.add(password ?? 'google:$googleToken');
    if (deleteAccountError != null) throw deleteAccountError!;
  }

  @override
  Future<void> forgetDeviceData(String userId) async {
    forgottenUsers.add(userId);
  }

  @override
  Future<void> changePassword(
    String userId,
    String oldPassword,
    String newPassword,
  ) async {
    changePasswordCalls.add([userId, oldPassword, newPassword]);
    if (changePasswordError != null) throw changePasswordError!;
  }

  @override
  Future<void> resetPassword(String token, String newPassword) async {
    resetPasswordCalls.add([token, newPassword]);
    if (resetPasswordError != null) throw resetPasswordError!;
  }

  @override
  Future<User> login(String username, String password) async => _user();

  @override
  Future<User> getCurrentUser(String userId) async {
    profileReads++;
    return _user();
  }

  @override
  Future<void> logout() async {
    logoutCalls += 1;
  }

  @override
  Future<void> saveUserToLocal(User user) async {}

  @override
  Future<User?> getUserFromLocal() async => null;
}

/// Đưa provider về trạng thái "đang đăng nhập" qua đúng luồng đăng nhập,
/// không cần API test riêng trong code sản phẩm.
Future<AuthProvider> _signedInProvider(_FakeAuthService service) async {
  final provider = AuthProvider(authService: service);
  await provider.login('victim', 'correct-horse');
  return provider;
}

const _json = {'content-type': 'application/json; charset=utf-8'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('đăng nhập dùng hồ sơ có sẵn, phản hồi làm mới sau đăng xuất bị bỏ', () async {
    final service = _FakeAuthService();
    final provider = await _signedInProvider(service);
    addTearDown(provider.dispose);
    expect(service.profileReads, 0);
    final refresh = provider.refreshUser();
    provider.resetState();
    await refresh;
    expect(provider.user, isNull);
    expect(service.profileReads, 1);
  });

  group('đổi mật khẩu', () {
    test('đổi thành công thì dọn phiên cục bộ', () async {
      final service = _FakeAuthService();
      final provider = await _signedInProvider(service);

      final error = await provider.changePassword('cu', 'mat-khau-moi');

      expect(error, isNull);
      expect(service.changePasswordCalls, [
        ['user-1', 'cu', 'mat-khau-moi'],
      ]);
      // Token đã bị backend thu hồi, phiên cục bộ phải bị xoá theo.
      expect(provider.user, isNull);
      expect(provider.isAuthenticated, isFalse);
    });

    test('không gọi API logout bằng token đã bị thu hồi', () async {
      final service = _FakeAuthService();
      final provider = await _signedInProvider(service);

      await provider.changePassword('cu', 'mat-khau-moi');

      expect(service.logoutCalls, 0);
    });

    test('đổi thất bại thì giữ nguyên phiên và có thông báo lỗi', () async {
      final service = _FakeAuthService()
        ..changePasswordError =
            UnauthorizedException('Mật khẩu cũ không chính xác.');
      final provider = await _signedInProvider(service);

      final error = await provider.changePassword('sai', 'mat-khau-moi');

      expect(error, 'Mật khẩu cũ không chính xác.');
      expect(provider.user, isNotNull);
    });

    test('chưa đăng nhập thì không gửi request nào', () async {
      final service = _FakeAuthService();
      final provider = AuthProvider(authService: service);

      final error = await provider.changePassword('cu', 'moi');

      expect(error, isNotNull);
      expect(service.changePasswordCalls, isEmpty);
    });
  });

  group('xoá tài khoản', () {
    test('xoá xong thì quên dữ liệu riêng trên máy và dọn phiên, không gọi logout', () async {
      final service = _FakeAuthService();
      final provider = await _signedInProvider(service);

      final error = await provider.deleteAccount(password: 'mat-khau');

      expect(error, isNull);
      expect(service.deleteAccountCalls, ['mat-khau']);
      expect(service.forgottenUsers, ['user-1']);
      expect(provider.user, isNull);
      expect(provider.isAuthenticated, isFalse);
      expect(service.logoutCalls, 0, reason: 'phiên ở server đã bị xoá cùng tài khoản');
    });

    test('sai mật khẩu thì giữ nguyên phiên, không xoá gì trên máy, trả câu báo lỗi', () async {
      final service = _FakeAuthService()..deleteAccountError = UnauthorizedException('Mật khẩu không đúng.');
      final provider = await _signedInProvider(service);

      final error = await provider.deleteAccount(password: 'doan-bua');

      expect(error, 'Mật khẩu không đúng.');
      expect(provider.user, isNotNull);
      expect(service.forgottenUsers, isEmpty);
    });

    test('dữ liệu riêng trên máy chỉ của đúng tài khoản bị xoá mới mất', () async {
      SharedPreferences.setMockInitialValues({
        'kana_progress_v1:user-1': '{}',
        'kanji_mnemonics_v1:user-1': '{}',
        'roadmap_checkpoints_v1:user-1': <String>[],
        'user_data_user-1': '{}',
        'kana_progress_v1:user-2': '{}',
        'theme_mode': 'dark',
      });

      await AuthService().forgetDeviceData('user-1');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'kana_progress_v1:user-2', 'theme_mode'});
    });
  });

  group('đặt lại mật khẩu', () {
    test('gửi đúng token và mật khẩu mới', () async {
      final service = _FakeAuthService();
      final provider = AuthProvider(authService: service);

      final error = await provider.resetPassword('token-abc', 'mat-khau-moi');

      expect(error, isNull);
      expect(service.resetPasswordCalls, [
        ['token-abc', 'mat-khau-moi'],
      ]);
    });

    test('token đặt lại không được lưu vào chỗ giữ access token', () async {
      final service = _FakeAuthService();
      final provider = AuthProvider(authService: service);

      await provider.resetPassword('token-abc', 'mat-khau-moi');

      expect(ApiClient().getToken(), isNull);
    });

    test('token hết hạn hoặc đã dùng trả về lỗi đọc được', () async {
      final service = _FakeAuthService()
        ..resetPasswordError = UnauthorizedException(
            'Link đặt lại mật khẩu đã được dùng hoặc không còn hiệu lực.');
      final provider = AuthProvider(authService: service);

      final error = await provider.resetPassword('token-cu', 'mat-khau-moi');

      expect(error, 'Link đặt lại mật khẩu đã được dùng hoặc không còn hiệu lực.');
      expect(error, isNot(contains('Exception:')));
    });
  });

  group('phiên hết hạn', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));
    tearDown(() => ApiClient().removeToken());

    test('backend báo SESSION_EXPIRED thì tự đăng xuất', () async {
      final provider = await _signedInProvider(_FakeAuthService());
      await ApiClient().setToken('token-het-han');
      var notified = 0;
      provider.addListener(() => notified++);

      await http.runWithClient(() async {
        await expectLater(
          ApiClient().get('/lesson'),
          throwsA(isA<UnauthorizedException>()
              .having((e) => e.code, 'code', 'SESSION_EXPIRED')),
        );
      },
          () => MockClient((_) async => http.Response.bytes(
              utf8.encode(jsonEncode({
                'message':
                    'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
                'code': 'SESSION_EXPIRED',
              })),
              401,
              headers: _json)));
      await pumpEventQueue();

      expect(provider.user, isNull);
      expect(provider.isAuthenticated, isFalse);
      expect(ApiClient().getToken(), isNull);
      expect(notified, greaterThan(0));
    });

    test('401 khác (sai mật khẩu cũ) không đăng xuất', () async {
      final provider = await _signedInProvider(_FakeAuthService());
      await ApiClient().setToken('token-con-han');

      await http.runWithClient(() async {
        await expectLater(
          ApiClient().put('/users/change-password/user-1', {}),
          throwsA(isA<UnauthorizedException>()),
        );
      },
          () => MockClient((_) async => http.Response.bytes(
              utf8.encode(jsonEncode({
                'message': 'Mật khẩu cũ không chính xác.',
                'code': 'UNAUTHORIZED',
              })),
              401,
              headers: _json)));
      await pumpEventQueue();

      expect(provider.user, isNotNull);
      expect(ApiClient().getToken(), 'token-con-han');
    });
  });
}
