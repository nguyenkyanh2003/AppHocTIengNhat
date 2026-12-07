import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/hanviet.dart';
import '../services/hanviet_service.dart';

/// Họ từ Hán Việt của chữ Kanji đang xem. Một khối riêng của trang chi tiết:
/// khối này lỗi thì chữ Kanji vẫn hiện đủ.
class KanjiFamilyProvider extends ChangeNotifier {
  KanjiFamilyProvider({HanvietService? service}) : _service = service ?? HanvietService();

  final HanvietService _service;

  ViewState<KanjiFamily> _state = const ViewState.idle();
  String? _kanjiId;
  bool _disposed = false;

  ViewState<KanjiFamily> get state => _state;

  Future<void> load(String kanjiId) async {
    _kanjiId = kanjiId;
    _state = const ViewState.loading();
    _notify();
    final next = await ViewState.guard(() => _service.family(kanjiId));
    // Đã chuyển sang chữ khác trong lúc chờ: kết quả cũ bỏ đi.
    if (_kanjiId != kanjiId) return;
    _state = next;
    _notify();
  }

  Future<void> retry() async {
    final id = _kanjiId;
    if (id != null) await load(id);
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
