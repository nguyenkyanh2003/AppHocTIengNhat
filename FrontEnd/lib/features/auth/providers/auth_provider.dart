import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/models/user.dart';
import '../models/google_sign_in_reply.dart';
import '../models/profile_changes.dart';
import '../models/registration_check.dart';
import '../services/auth_service.dart';
import '../services/google_account_picker.dart';

/// Phiên đăng nhập và người dùng hiện tại.
///
/// Mọi thao tác trả `null` khi xong hoặc câu báo lỗi (đã viết cho người dùng
/// đọc) để màn hiện tại chỗ.
class AuthProvider extends ChangeNotifier {
  /// Nhận service và client qua constructor để test truyền bản giả.
  AuthProvider({AuthService? authService, ApiClient? apiClient, GoogleAccountPicker? googlePicker})
      : _authService = authService ?? AuthService(),
        _apiClient = apiClient ?? ApiClient(),
        _google = googlePicker ?? GoogleAccountPicker() {
    _apiClient.onSessionExpired = _handleSessionExpired;
  }

  final AuthService _authService;
  final ApiClient _apiClient;
  final GoogleAccountPicker _google;

  User? _user;
  bool _busy = false;
  bool _sessionRestored = false;

  User? get user => _user;

  /// `true` khi một thao tác do người dùng bấm (đăng nhập, đổi mật khẩu, sửa
  /// hồ sơ...) đang chạy. Đừng dùng cờ này để quyết định điều hướng — xem
  /// [sessionRestored].
  bool get isBusy => _busy;

  /// `true` sau khi [init] chạy xong, bất kể có phiên hay không. Router chờ
  /// đúng cờ này rồi mới quyết định chuyển trang.
  bool get sessionRestored => _sessionRestored;
  bool get isAuthenticated => _user != null && _apiClient.getToken() != null;
  bool get isAdmin => _user?.role == 'admin';

  /// Khôi phục phiên đã lưu, rồi làm mới hồ sơ từ server nếu được.
  Future<void> init() async {
    try {
      if (_apiClient.getToken() != null) {
        _user = await _authService.getUserFromLocal();
        if (_user == null) {
          // Có token mà không có hồ sơ: phiên hỏng, dọn sạch để đăng nhập lại.
          await _clearLocalSession();
        } else {
          notifyListeners();
          await refreshUser();
        }
      }
    } finally {
      _sessionRestored = true;
      notifyListeners();
    }
  }

  Future<String?> login(String username, String password) => _run(() async {
        // /users/login đã trả đủ hồ sơ và vai trò hiện tại.
        await _setUser(await _authService.login(username, password));
      });

  /// Bản build này có đăng nhập Google hay không; không thì mọi nút Google đều ẩn.
  bool get googleEnabled => _google.isConfigured;

  /// Web: nút do Google vẽ, kết quả tới qua [googleTokens] thay vì [pickGoogleAccount].
  bool get googleUsesOwnButton => _google.usesGoogleButton;

  Stream<String> get googleTokens => _google.idTokens;

  Future<String?> prepareGoogle() async => (await ViewState.guard(_google.prepare)).errorOrNull;

  /// Mở bảng chọn tài khoản. Dữ liệu `null` là người dùng đóng bảng, không phải lỗi.
  Future<ViewState<String?>> pickGoogleAccount() => ViewState.guard(_google.pick);

  /// Tài khoản Google của người mới, chờ chọn trình độ ở màn kế tiếp. Chỉ nằm trong
  /// bộ nhớ: ID token sống một giờ và không được ghi xuống máy.
  ({String idToken, String email})? get pendingGoogleSignup => _pendingGoogleSignup;
  ({String idToken, String email})? _pendingGoogleSignup;

  /// Gửi ID token lên server. Kết quả khác [GoogleSignedIn] là còn cần hỏi thêm, rồi
  /// gọi lại với [level] hoặc [password].
  Future<ViewState<GoogleSignInReply>> signInWithGoogle(String idToken, {String? level, String? password}) async {
    GoogleSignInReply? reply;
    final error = await _run(() async {
      final answer = reply = await _authService.loginWithGoogle(idToken, level: level, password: password);
      _pendingGoogleSignup =
          answer is GoogleSignupRequired ? (idToken: idToken, email: answer.email) : null;
      if (answer is GoogleSignedIn) await _setUser(answer.user);
    });
    return error == null ? ViewState.data(reply!) : ViewState.failure(error);
  }

  Future<String?> register(String username, String fullName, String email, String password, {String? level}) =>
      _run(() => _authService.register(
            username: username,
            fullName: fullName,
            email: email,
            password: password,
            level: level,
          ));

  /// Tên đăng nhập và email còn trống không, để form báo trùng ngay ở ô vừa nhập.
  Future<ViewState<RegistrationCheck>> checkRegistration(String username, String email) =>
      ViewState.guard(() => _authService.checkRegistration(username: username, email: email));

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    notifyListeners();
  }

  /// Xoá state trên máy (đổi tài khoản). `sessionRestored` giữ nguyên: phiên
  /// đã khôi phục xong, xoá state không đưa ứng dụng về trạng thái khởi động.
  void resetState() {
    _user = null;
    notifyListeners();
  }

  Future<String?> updateProfile(ProfileChanges changes) =>
      _run(() async => _setUser(await _authService.updateProfile(_requireUser().id, changes)));

  Future<String?> uploadAvatar(List<int> imageBytes, String fileName) =>
      _run(() async => _setUser(await _authService.uploadAvatar(_requireUser().id, imageBytes, fileName)));

  /// Đổi mật khẩu của chính người dùng đang đăng nhập.
  ///
  /// Backend thu hồi mọi access token của tài khoản ngay khi đổi, nên xong là
  /// dọn phiên cục bộ — màn gọi phải đưa người dùng về đăng nhập. Không gọi API
  /// logout: token hiện tại đã chết, lỗi của request đó không được chặn việc dọn.
  Future<String?> changePassword(String oldPassword, String newPassword) => _run(() async {
        await _authService.changePassword(_requireUser().id, oldPassword, newPassword);
        await _clearLocalSession();
      });

  /// Xoá vĩnh viễn tài khoản đang đăng nhập. Xong thì phiên trên máy cũng hết:
  /// màn gọi dọn dữ liệu provider và đưa người dùng về đăng nhập. Dọn dữ liệu
  /// riêng trên máy hỏng không biến việc xoá đã xong ở server thành "thất bại".
  /// Xác nhận bằng [password], hoặc [googleToken] với tài khoản không có mật khẩu.
  Future<String?> deleteAccount({String? password, String? googleToken}) => _run(() async {
        final userId = _requireUser().id;
        await _authService.deleteAccount(password: password, googleToken: googleToken);
        await ViewState.guard(() => _authService.forgetDeviceData(userId));
        await _clearLocalSession();
      });

  Future<String?> forgotPassword(String email) => _run(() => _authService.forgotPassword(email));

  Future<String?> resetPassword(String token, String newPassword) =>
      _run(() => _authService.resetPassword(token, newPassword));

  /// Làm mới hồ sơ từ server; lỗi thì giữ hồ sơ đang có.
  Future<void> refreshUser() async {
    final current = _user;
    if (current == null) return;
    final fresh = await ViewState.guard(() => _authService.getCurrentUser(current.id));
    if (!identical(current, _user)) return;
    if (fresh.valueOrNull case final user?) await _setUser(user);
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_busy) return 'Thao tác trước vẫn đang chạy.';
    _busy = true;
    notifyListeners();
    final result = await ViewState.guard(action);
    _busy = false;
    notifyListeners();
    return result.errorOrNull;
  }

  User _requireUser() => _user ?? (throw ApiException('Bạn chưa đăng nhập.'));

  Future<void> _setUser(User user) async {
    _user = user;
    await _authService.saveUserToLocal(user);
    notifyListeners();
  }

  /// Phiên ở server đã kết thúc (đổi mật khẩu, hết hạn): lỗi khi dọn kho trên
  /// máy không được biến việc đã xong thành "thất bại".
  Future<void> _clearLocalSession() async {
    _user = null;
    await ViewState.guard(() async {
      await _apiClient.removeToken();
      await _apiClient.clearAllData();
    });
  }

  /// Token hết hạn hoặc bị thu hồi: dọn phiên cục bộ rồi báo cho router, router
  /// thấy [isAuthenticated] về `false` sẽ tự chuyển sang màn đăng nhập.
  Future<void> _handleSessionExpired() async {
    if (_user == null && _apiClient.getToken() == null) return;
    await _clearLocalSession();
    notifyListeners();
  }

  @override
  void dispose() {
    _user = null;
    if (_apiClient.onSessionExpired == _handleSessionExpired) {
      _apiClient.onSessionExpired = null;
    }
    super.dispose();
  }
}
