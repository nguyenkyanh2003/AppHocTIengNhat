import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/course_path.dart';
import '../services/course_path_service.dart';

/// Lộ trình của trình độ đang xem.
class CoursePathProvider extends ChangeNotifier {
  CoursePathProvider({CoursePathService? service})
      : _service = service ?? CoursePathService();

  final CoursePathService _service;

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
  Future<void> open({required String defaultLevel}) {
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

    final result = await ViewState.guard(() => _service.load(level: level));
    // Người học đã đổi trình độ trong lúc chờ: bỏ kết quả cũ.
    if (generation != _generation) return;
    _path = result;
    _notify();
  }

  /// Xoá toàn bộ state (đăng xuất). Phản hồi đang chạy của phiên trước bị bỏ.
  void clear() {
    _generation++;
    _opened = false;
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
