import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/kanji.dart';
import '../models/kanji_handwriting.dart';
import '../models/kanji_strokes.dart';
import '../services/kanji_service.dart';

/// Tìm Kanji bằng viết tay trong một cấp độ: tải nét mẫu của cả cấp một lần,
/// mỗi nét vẽ xong là xếp lại các chữ giống nhất.
class KanjiHandwritingProvider extends ChangeNotifier {
  KanjiHandwritingProvider({KanjiService? service}) : _service = service ?? KanjiService();

  final KanjiService _service;
  final Map<String, List<(Kanji, HandwritingShape)>> _cache = {};
  String _level = 'N5';
  ViewState<List<(Kanji, HandwritingShape)>> _pool = const ViewState.idle();
  final List<List<Offset>> _strokes = [];
  List<Kanji> _candidates = const [];
  int _generation = 0;
  bool _disposed = false;

  String get level => _level;
  ViewState<List<(Kanji, HandwritingShape)>> get pool => _pool;
  List<List<Offset>> get strokes => List.unmodifiable(_strokes);
  List<Kanji> get candidates => _candidates;

  /// Đổi cấp độ thì giữ nét đang vẽ, chỉ đổi kho chữ để so.
  Future<void> load(String level) async {
    final generation = ++_generation;
    _level = level;
    final cached = _cache[level];
    _pool = cached != null ? ViewState.data(cached) : const ViewState.loading();
    _rank();
    if (cached != null) return;

    final loaded = await ViewState.guard(() => _loadLevel(level));
    if (_disposed || generation != _generation) return;
    if (loaded.valueOrNull case final shapes?) _cache[level] = shapes;
    _pool = loaded;
    _rank();
  }

  Future<List<(Kanji, HandwritingShape)>> _loadLevel(String level) async {
    final shapes = <(Kanji, HandwritingShape)>[];
    for (var page = 1; page <= 20; page++) {
      final result = await _service.list(page: page, limit: 100, level: level);
      for (final kanji in result.items) {
        final strokes = KanjiStrokes.parse(kanji.strokeOrderSvg);
        if (strokes != null && strokes.points.isNotEmpty) {
          shapes.add((kanji, HandwritingShape.fromStrokes(strokes.points)));
        }
      }
      if (!result.hasMore) break;
    }
    return shapes;
  }

  /// Một nét vừa vẽ xong, trong khung 109 × 109 của KanjiVG.
  void addStroke(List<Offset> points) {
    if (points.length < 2) return;
    _strokes.add(points);
    _rank();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    _rank();
  }

  void clear() {
    _strokes.clear();
    _rank();
  }

  void _rank() {
    final pool = _pool.valueOrNull;
    _candidates = pool == null || _strokes.isEmpty ? const [] : rankHandwriting(_strokes, pool);
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
