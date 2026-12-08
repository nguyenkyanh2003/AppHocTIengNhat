import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/grammar.dart';
import '../models/grammar_cloze.dart';
import '../services/grammar_service.dart';

/// Ít câu hơn thế thì cấp độ chưa đủ ví dụ để thành một lượt.
const grammarClozeMinimum = 3;

/// Một lượt điền mẫu ngữ pháp của một cấp độ: chấm ngay khi chọn, cuối lượt
/// liệt kê các mẫu còn nhầm. Không ghi tiến độ hay lịch ôn.
class GrammarPracticeProvider extends ChangeNotifier {
  GrammarPracticeProvider({GrammarService? service, Random? random})
      : _service = service ?? GrammarService(),
        _random = random ?? Random();

  final GrammarService _service;
  final Random _random;

  /// Mẫu của cấp độ đang luyện, giữ lại để lượt sau không phải tải lại.
  List<Grammar>? _grammars;
  String _level = 'N5';
  ViewState<List<GrammarCloze>> _questions = const ViewState.idle();
  int _index = 0;
  int? _picked;
  int _correct = 0;
  final List<GrammarCloze> _missed = [];
  final List<bool> _verdicts = [];
  bool _disposed = false;

  String get level => _level;
  ViewState<List<GrammarCloze>> get questions => _questions;
  int get index => _index;
  int get total => _questions.valueOrNull?.length ?? 0;
  int? get picked => _picked;
  bool get isAnswered => _picked != null;
  int get correctCount => _correct;
  List<GrammarCloze> get missed => List.unmodifiable(_missed);
  bool get isFinished => total > 0 && _index >= total;

  /// Kết quả từng câu theo thứ tự lượt; `null` ở câu chưa trả lời — cho hàng ô ở đầu phiên.
  List<bool?> get verdicts => [..._verdicts, for (var i = _verdicts.length; i < total; i++) null];

  GrammarCloze? get current {
    final list = _questions.valueOrNull;
    return list == null || _index >= list.length ? null : list[_index];
  }

  /// Bắt đầu một lượt. Cùng cấp độ thì dựng lượt mới từ các mẫu đã tải.
  Future<void> start(String level) async {
    if (level != _level) _grammars = null;
    _level = level;
    _index = 0;
    _picked = null;
    _correct = 0;
    _missed.clear();
    _questions = const ViewState.loading();
    _verdicts.clear();
    _notify();

    final loaded = _grammars != null ? ViewState.data(_grammars!) : await ViewState.guard(() => _loadLevel(level));
    if (_disposed) return;
    _grammars = loaded.valueOrNull;
    _questions = loaded.map((grammars) {
      final built = buildGrammarCloze(grammars, random: _random);
      return built.length < grammarClozeMinimum ? const <GrammarCloze>[] : built;
    });
    _notify();
  }

  /// Cả cấp độ: một cấp có vài chục mẫu nên thường chỉ một trang.
  Future<List<Grammar>> _loadLevel(String level) async {
    final grammars = <Grammar>[];
    for (var page = 1; page <= 5; page++) {
      final result = await _service.list(page: page, limit: 100, level: level);
      grammars.addAll(result.items);
      if (!result.hasMore) break;
    }
    return grammars;
  }

  void pick(int choice) {
    final question = current;
    if (question == null || _picked != null) return;
    _picked = choice;
    _verdicts.add(choice == question.answer);
    if (choice == question.answer) {
      _correct++;
    } else {
      _missed.add(question);
    }
    _notify();
  }

  void next() {
    if (_picked == null) return;
    _index++;
    _picked = null;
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
