import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/course_path.dart';
import '../services/checkpoint_progress_service.dart';
import '../services/course_path_service.dart';

/// Lộ trình của trình độ đang xem.
class CoursePathProvider extends ChangeNotifier {
  CoursePathProvider({CoursePathService? service, CheckpointProgressService? checkpoints})
      : _service = service ?? CoursePathService(),
        _checkpoints = checkpoints ?? CheckpointProgressService();

  final CoursePathService _service;
  final CheckpointProgressService _checkpoints;
  String _userKey = 'guest';

  ViewState<CoursePath> _path = const ViewState.idle();
  String? _level;
  bool _opened = false;
  int _generation = 0;
  bool _disposed = false;

  ViewState<CoursePath> get path => _path;

  /// Trình độ đang xem; `null` khi chưa mở màn lần nào.
  String? get level => _level;

  /// Mở màn. Lần đầu trong phiên dùng [defaultLevel] (trình độ của người học);
  /// lần sau giữ trình độ họ đã chọn, chỉ tải lại khi lần trước lỗi.
  /// [userKey] chọn tiến độ chặng ôn của tài khoản nào trên máy này.
  Future<void> open({required String defaultLevel, String userKey = 'guest'}) {
    _userKey = userKey;
    if (!_opened) {
      _opened = true;
      return setLevel(defaultLevel);
    }
    return _path is ViewFailure ? reload() : Future.value();
  }

  Future<void> setLevel(String level) {
    if (level == _level && _path.hasData) return Future.value();
    _level = level;
    return reload();
  }

  Future<void> reload() async {
    final level = _level;
    if (level == null) return;
    final generation = ++_generation;

    // Giữ lộ trình đang hiện trong lúc chờ: đổi trình độ không làm trang trắng.
    if (!_path.hasData) {
      _path = const ViewState.loading();
      _notify();
    }

    final result = await ViewState.guard(() async {
      final path = await _service.load(level: level);
      return path.withPassedCheckpoints(await _passedCheckpoints());
    });
    // Người học đã đổi trình độ trong lúc chờ: bỏ kết quả cũ.
    if (generation != _generation) return;
    _path = result;
    _notify();
  }

  /// Chặng ôn đã qua. Đọc bộ nhớ máy lỗi thì coi như chưa qua chặng nào, chứ
  /// không làm hỏng cả lộ trình đã tải được từ server.
  Future<Set<String>> _passedCheckpoints() async {
    try {
      return await _checkpoints.passed(_userKey);
    } catch (_) {
      return const {};
    }
  }

  /// Xoá toàn bộ state (đăng xuất). Phản hồi đang chạy của phiên trước bị bỏ.
  void clear() {
    _generation++;
    _opened = false;
    _userKey = 'guest';
    _level = null;
    _path = const ViewState.idle();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
