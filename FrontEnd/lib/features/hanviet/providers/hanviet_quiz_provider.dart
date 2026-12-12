import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../models/hanviet.dart';
import '../services/hanviet_service.dart';

/// Một lượt "đoán nghĩa qua Hán Việt": tải bộ câu, chấm từng câu ngay khi chọn,
/// đếm số đúng và nhớ các câu sai để xem lại ở cuối lượt — rồi đưa các từ sai
/// vào lịch ôn, để lỗi hôm nay quay lại ngày mai thay vì mất theo lượt chơi.
class HanvietQuizProvider extends ChangeNotifier {
  HanvietQuizProvider({HanvietService? service}) : _service = service ?? HanvietService();

  final HanvietService _service;

  ViewState<List<HanvietQuestion>> _questions = const ViewState.idle();
  String _level = 'N5';
  int _index = 0;
  int? _picked;
  int _correct = 0;
  final List<HanvietQuestion> _missed = [];
  final List<bool> _verdicts = [];
  final Set<String> _inReview = {};
  ViewState<int> _reviewAdd = const ViewState.idle();
  int _generation = 0;
  bool _disposed = false;
  bool _begun = false;

  ViewState<List<HanvietQuestion>> get questions => _questions;
  String get level => _level;
  int get index => _index;
  int get total => _questions.valueOrNull?.length ?? 0;
  int get correctCount => _correct;
  List<HanvietQuestion> get missed => List.unmodifiable(_missed);

  /// Câu sai đưa được vào lịch ôn: từ thường, không phải câu bẫy.
  List<HanvietQuestion> get reviewable => [
        for (final question in _missed)
          if (question.vocabularyId != null) question,
      ];

  /// Đưa từ sai vào lịch ôn: `data` là số từ đã thêm.
  ViewState<int> get reviewAdd => _reviewAdd;

  /// Lựa chọn của câu đang làm; `null` khi chưa chọn.
  int? get picked => _picked;
  bool get isAnswered => _picked != null;
  bool get isFinished => _questions.hasData && _index >= total;

  /// Kết quả từng câu theo thứ tự lượt; `null` ở câu chưa trả lời — cho hàng ô ở đầu phiên.
  List<bool?> get verdicts => [..._verdicts, for (var i = _verdicts.length; i < total; i++) null];

  /// Đã bấm "Bắt đầu". Cấp chọn ở màn mở đầu; đã vào câu đầu thì cấp không đổi
  /// được nữa, nên một chạm nhầm không xoá mất lượt đang làm.
  bool get hasBegun => _begun;

  HanvietQuestion? get current {
    final list = _questions.valueOrNull;
    if (list == null || _index >= list.length) return null;
    return list[_index];
  }

  /// Tải bộ câu cho một lượt mới. Truyền [level] là chọn cấp: lượt dừng ở màn
  /// mở đầu chờ [begin]. Không truyền (làm lượt mới, thử lại) thì giữ nguyên
  /// cấp và giữ nguyên việc đã bắt đầu hay chưa.
  Future<void> start({String? level}) async {
    final generation = ++_generation;
    if (level != null) {
      _level = level;
      _begun = false;
    }
    _questions = const ViewState.loading();
    _resetProgress();
    _notify();

    final next = await ViewState.guard(() => _service.quiz(level: _level));
    if (generation != _generation) return;
    _questions = next;
    _notify();
  }

  /// Vào câu đầu của bộ câu đã tải.
  void begin() {
    if (_begun || total == 0) return;
    _begun = true;
    _notify();
  }

  /// Chọn một đáp án. Đã chọn rồi thì bỏ qua: mỗi câu chỉ chấm một lần.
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

  /// Đưa mọi từ sai vào lịch ôn. Lỗi giữa chừng thì dừng và báo; lần bấm sau
  /// chỉ gửi những từ còn thiếu.
  Future<void> addMissedToReview() async {
    final words = reviewable;
    if (_reviewAdd.isLoading || words.isEmpty) return;
    final generation = _generation;
    _reviewAdd = const ViewState.loading();
    _notify();

    for (final question in words) {
      final id = question.vocabularyId!;
      if (_inReview.contains(id)) continue;
      final added = await ViewState.guard(() => _service.addToReview(id));
      if (generation != _generation) return;
      if (added.errorOrNull != null) {
        _reviewAdd = ViewState.failure('Chưa thêm được「${question.word}」vào lịch ôn. Kiểm tra kết nối rồi bấm lại.');
        _notify();
        return;
      }
      _inReview.add(id);
    }
    _reviewAdd = ViewState.data(words.length);
    _notify();
  }

  void _resetProgress() {
    _index = 0;
    _picked = null;
    _correct = 0;
    _missed.clear();
    _inReview.clear();
    _verdicts.clear();
    _reviewAdd = const ViewState.idle();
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
