import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';
import '../services/kana_progress_service.dart';

/// Bảng chữ cái: loại chữ đang xem và tiến độ thuộc mặt chữ của người học.
class KanaChartProvider extends ChangeNotifier {
  KanaChartProvider({KanaProgressService? service}) : _service = service ?? KanaProgressService();

  final KanaProgressService _service;

  ViewState<KanaProgress> _progress = const ViewState.idle();
  KanaScript _script = KanaScript.hiragana;
  String _userKey = '';
  bool _disposed = false;

  ViewState<KanaProgress> get progress => _progress;
  KanaScript get script => _script;

  Future<void> load(String userKey) async {
    _userKey = userKey;
    _progress = const ViewState.loading();
    _notify();
    _progress = await ViewState.guard(() => _service.load(userKey));
    _notify();
  }

  /// Đọc lại sau một lượt luyện, không qua trạng thái đang tải: bảng giữ
  /// nguyên chỗ cuộn, chỉ các ô vừa thuộc đổi màu.
  Future<void> refresh() async {
    final next = await ViewState.guard(() => _service.load(_userKey));
    if (next.hasData) _progress = next;
    _notify();
  }

  void setScript(KanaScript script) {
    if (script == _script) return;
    _script = script;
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
