import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/api_client.dart';

/// Mở bảng chọn tài khoản của Google và lấy ID token để gửi lên server.
///
/// Android gọi [pick] từ nút của ứng dụng. Trên web Google bắt buộc dùng nút do họ
/// vẽ, nên token tới qua [idTokens] sau khi người dùng bấm nút đó.
class GoogleAccountPicker {
  /// Client ID loại **Web**, dùng cho cả web lẫn Android; phải trùng `GOOGLE_CLIENT_ID`
  /// của server. Không phải secret. Build không truyền thì ứng dụng ẩn nút Google.
  static const _clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  static const _loadTimeout = Duration(seconds: 15);

  bool get isConfigured => _clientId.isNotEmpty && (kIsWeb || defaultTargetPlatform == TargetPlatform.android);

  /// Nút phải do Google vẽ.
  bool get usesGoogleButton => kIsWeb;

  Future<void>? _ready;

  /// Nạp bộ đăng nhập của Google; gọi nhiều lần chỉ nạp một lần, hỏng thì lần sau nạp lại.
  Future<void> prepare() async {
    final loading = _ready ??= GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? _clientId : null,
      serverClientId: kIsWeb ? null : _clientId,
    );
    try {
      await loading.timeout(_loadTimeout);
    } on TimeoutException {
      // Vẫn giữ lần nạp đang chạy: mạng chậm thì lần hỏi sau có thể đã xong.
      throw ApiException('Chưa tải được nút đăng nhập Google. Kiểm tra mạng rồi tải lại trang.');
    } catch (error) {
      _ready = null;
      debugPrint('Không nạp được đăng nhập Google: $error');
      throw ApiException('Chưa tải được đăng nhập Google. Vui lòng thử lại.');
    }
  }

  Stream<String> get idTokens => GoogleSignIn.instance.authenticationEvents
      .where((event) => event is GoogleSignInAuthenticationEventSignIn)
      .map((event) => (event as GoogleSignInAuthenticationEventSignIn).user.authentication.idToken)
      .where((token) => token != null)
      .cast<String>();

  /// ID token của tài khoản vừa chọn; `null` khi người dùng đóng bảng chọn.
  Future<String?> pick() async {
    await prepare();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw ApiException('Google không trả về xác nhận đăng nhập. Vui lòng thử lại.');
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      debugPrint('Đăng nhập Google hỏng: $error');
      throw ApiException('Chưa mở được đăng nhập Google. Kiểm tra mạng và Google Play Services rồi thử lại.');
    }
  }
}
