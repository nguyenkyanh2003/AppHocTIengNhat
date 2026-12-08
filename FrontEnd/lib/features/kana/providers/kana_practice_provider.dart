import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/kana.dart';
import '../models/kana_progress.dart';
import '../models/kana_quiz.dart';
import '../services/kana_progress_service.dart';

/// Một lượt luyện mặt chữ: hàng đang học (hoặc hàng được chọn), chấm ngay khi
/// chọn, lưu tiến độ sau mỗi câu — bỏ ngang giữa lượt vẫn giữ những câu đã làm.
class KanaPracticeProvider extends ChangeNotifier {
  KanaPracticeProvider({KanaProgressService? service, Random? random})
      : _service = service ?? KanaProgressService(),
        _random = random ?? Random();

  final KanaProgressService _service;
  final Random _random;

  ViewState<List<KanaQuestion>> _questions = const ViewState.idle();
  KanaProgress _progress = const KanaProgress();
  KanaScript _script = KanaScript.hiragana;
  KanaRow? _row;
  String _userKey = '';
  int _index = 0;
  int? _picked;
  int _correct = 0;
  final List<KanaQuestion> _missed = [];
  final List<bool> _verdicts = [];
  String? _saveError;
  bool _disposed = false;

  ViewState<List<KanaQuestion>> get questions => _questions;
  KanaScript get script => _script;
  KanaRow? get row => _row;
  int get index => _index;
  int get total => _questions.valueOrNull?.length ?? 0;
  int? get picked => _picked;
  bool get isAnswered => _picked != null;
  int get correctCount => _correct;
  List<KanaQuestion> get missed => List.unmodifiable(_missed);
  bool get isFinished => _questions.hasData && _index >= total;

  /// Kết quả từng câu theo thứ tự lượt; `null` ở câu chưa trả lời — cho hàng ô ở đầu phiên.
  List<bool?> get verdicts => [..._verdicts, for (var i = _verdicts.length; i < total; i++) null];

  /// Lưu tiến độ lỗi ở một câu nào đó; lượt vẫn làm tiếp được.
  String? get saveError => _saveError;

  /// Số chữ của hàng vừa luyện đã thuộc, sau các câu đã làm.
  int get rowLearned => _row?.kana.where((kana) => _progress.isLearned(kana.of(_script))).length ?? 0;

  KanaQuestion? get current {
    final list = _questions.valueOrNull;
    return list == null || _index >= list.length ? null : list[_index];
  }

  /// Bắt đầu một lượt. Không chỉ [row] thì luyện hàng đầu tiên còn chữ chưa
  /// thuộc; thuộc cả bảng rồi thì luyện lại từ hàng あ.
  Future<void> start({required String userKey, required KanaScript script, KanaRow? row}) async {
    _userKey = userKey;
    _script = script;
    _index = 0;
    _picked = null;
    _correct = 0;
    _missed.clear();
    _saveError = null;
    _verdicts.clear();
    _questions = const ViewState.loading();
    _notify();

    final loaded = await ViewState.guard(() => _service.load(userKey));
    _questions = loaded.map((progress) {
      _progress = progress;
      _row = row ?? progress.nextRow(script) ?? kanaRows.first;
      return buildKanaQuiz(row: _row!, script: script, progress: progress, random: _random);
    });
    _notify();
  }

  Future<void> pick(int choice) async {
    final question = current;
    if (question == null || _picked != null) return;
    _picked = choice;
    final correct = choice == question.answer;
    _verdicts.add(correct);
    if (correct) {
      _correct++;
    } else {
      _missed.add(question);
    }
    _progress = _progress.record(question.character, correct: correct);
    _notify();

    final saved = await ViewState.guard(() => _service.save(_userKey, _progress));
    if (saved.errorOrNull != null) {
      _saveError = 'Chưa lưu được tiến độ trên máy này. Kết quả lượt này có thể không được giữ.';
      _notify();
    }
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
