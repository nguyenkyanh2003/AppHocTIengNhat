import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../../kanji/models/kanji_strokes.dart';
import '../services/kana_strokes_service.dart';

/// Nét viết của một chữ Kana cho màn luyện viết; `data(null)` là chữ không có
/// nét mẫu (âm ghép).
class KanaStrokesProvider extends ChangeNotifier {
  KanaStrokesProvider({KanaStrokesService? service}) : _service = service ?? KanaStrokesService();

  final KanaStrokesService _service;
  ViewState<KanjiStrokes?> _strokes = const ViewState.idle();
  String _character = '';
  bool _disposed = false;

  ViewState<KanjiStrokes?> get strokes => _strokes;

  Future<void> load(String character) async {
    _character = character;
    _strokes = const ViewState.loading();
    _notify();
    final loaded = await ViewState.guard(() => _service.strokesOf(character));
    if (character != _character) return;
    _strokes = loaded;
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
