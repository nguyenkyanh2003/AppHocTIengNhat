import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/listening.dart';
import '../services/listening_service.dart';

/// Danh sách bài nghe theo quyển, giữ lại khi chuyển qua lại giữa các quyển.
class ListeningProvider extends ChangeNotifier {
  ListeningProvider({ListeningService? service}) : _service = service ?? ListeningService();

  final ListeningService _service;
  final Map<String, ViewState<List<ListeningTrack>>> _tracks = {};
  final Map<String, int> _generations = {};
  bool _disposed = false;

  ViewState<List<ListeningTrack>> tracksOf(String book) => _tracks[book] ?? const ViewState.idle();

  /// Tải bài nghe của [book]. Đã có thì chỉ tải lại khi [force].
  Future<void> load(String book, {bool force = false}) async {
    if (!force && _tracks[book] is ViewData) return;
    final generation = (_generations[book] ?? 0) + 1;
    _generations[book] = generation;
    // Tải lại sau khi nộp bài: giữ danh sách cũ trên màn trong lúc chờ.
    if (_tracks[book] is! ViewData) {
      _tracks[book] = const ViewState.loading();
      _notify();
    }

    final result = await ViewState.guard(() => _service.tracks(book: book));
    if (_generations[book] != generation) return;
    _tracks[book] = result;
    _notify();
  }

  /// Về trạng thái chưa tải (đăng xuất).
  void clear() {
    _tracks.clear();
    _generations.updateAll((_, generation) => generation + 1);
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
