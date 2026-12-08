import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../services/kanji_mnemonic_service.dart';

/// Mẹo nhớ tự viết của một chữ trên màn chi tiết. Giá trị rỗng là chưa viết.
class KanjiMnemonicProvider extends ChangeNotifier {
  KanjiMnemonicProvider({KanjiMnemonicService? service}) : _service = service ?? KanjiMnemonicService();

  final KanjiMnemonicService _service;
  ViewState<String> _note = const ViewState.idle();
  String _userKey = 'guest';
  String _kanjiId = '';
  bool _disposed = false;

  ViewState<String> get note => _note;

  Future<void> load({required String userKey, required String kanjiId}) async {
    _userKey = userKey;
    _kanjiId = kanjiId;
    _note = const ViewState.loading();
    _notify();
    _note = await ViewState.guard(() async => await _service.load(userKey, kanjiId) ?? '');
    _notify();
  }

  /// Lưu (chuỗi rỗng là xoá). Trả về câu báo lỗi, hoặc `null` khi đã lưu.
  Future<String?> save(String text) async {
    final saved = await ViewState.guard(() => _service.save(_userKey, _kanjiId, text));
    if (saved.errorOrNull != null) return 'Chưa lưu được mẹo nhớ trên máy này.';
    final trimmed = text.trim();
    _note = ViewState.data(trimmed.length > KanjiMnemonicService.maxLength
        ? trimmed.substring(0, KanjiMnemonicService.maxLength)
        : trimmed);
    _notify();
    return null;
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
