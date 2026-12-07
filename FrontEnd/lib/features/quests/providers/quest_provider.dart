import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/daily_quests.dart';
import '../services/quest_service.dart';

/// Nhiệm vụ hôm nay và lượt nhận thưởng.
///
/// Mọi hoạt động tính vào nhiệm vụ đều cho XP, và màn nào cấp XP cũng tải lại
/// chuỗi ngày. Vì vậy provider nghe tổng XP ([syncXp]) thay vì bắt từng màn học
/// nhớ gọi thêm một lần tải nữa: XP đổi là tiến độ nhiệm vụ có thể đã đổi.
class QuestProvider extends ChangeNotifier {
  QuestProvider({QuestService? service}) : _service = service ?? QuestService();

  final QuestService _service;

  ViewState<DailyQuests> _state = const ViewState.idle();
  bool _claiming = false;
  bool _justClaimed = false;
  int? _seenXp;
  int _generation = 0;
  bool _disposed = false;

  ViewState<DailyQuests> get state => _state;
  bool get isClaiming => _claiming;

  /// Vừa nhận thưởng trong phiên này — để con dấu chỉ "đóng" một lần, không
  /// đóng lại mỗi lần mở Trang chủ.
  bool get justClaimed => _justClaimed;

  /// Tải (lại). Đang có dữ liệu thì giữ nguyên trong lúc chờ và khi lần tải
  /// lại hỏng: mất mạng một lần không xoá trắng thẻ nhiệm vụ.
  Future<void> load() async {
    final generation = ++_generation;
    if (!_state.hasData) {
      _state = const ViewState.loading();
      _notify();
    }
    final next = await ViewState.guard(_service.today);
    if (generation != _generation) return;
    if (next is ViewFailure<DailyQuests> && _state.hasData) return;
    _state = next;
    _notify();
  }

  /// Nhận thưởng. Trả `null` khi xong, ngược lại là câu báo lỗi để hiện ra.
  Future<String?> claim() async {
    if (_claiming) return null;
    _claiming = true;
    _notify();

    final result = await ViewState.guard(_service.claim);
    _claiming = false;
    final claim = result.valueOrNull;
    if (claim != null) {
      _generation++;
      _state = ViewState.data(claim.quests);
      _justClaimed = claim.xpAwarded > 0;
    }
    _notify();
    return result.errorOrNull;
  }

  /// Gọi mỗi khi tóm tắt chuỗi ngày đổi. Lần đầu chỉ ghi nhớ; tổng XP đổi
  /// sau đó thì tải lại nhiệm vụ (trễ một vi tác vụ vì hàm này chạy trong lúc
  /// cây widget đang dựng).
  void syncXp(int? totalXp) {
    if (totalXp == null) return;
    final previous = _seenXp;
    _seenXp = totalXp;
    if (previous == null || previous == totalXp || !_state.hasData) return;
    scheduleMicrotask(() {
      if (!_disposed) load();
    });
  }

  void clear() {
    _generation++;
    _state = const ViewState.idle();
    _claiming = false;
    _justClaimed = false;
    _seenXp = null;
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
