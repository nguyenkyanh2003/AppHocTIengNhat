import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../../../core/utils/attempt_id.dart';
import '../models/listening.dart';
import '../services/listening_service.dart';

/// Các bước của một lượt nghe.
enum ListeningPhase {
  /// Xem bài nghe nói về gì và từ vựng cần biết.
  prepare,

  /// Nghe và trả lời từng câu.
  questions,

  /// Kết quả, đáp án và lời thoại để nghe lại.
  result,
}

/// Một lượt nghe, sống cùng màn luyện nghe.
///
/// Câu trả lời chỉ được chấm khi nộp, như phần nghe của đề JLPT: người học
/// đổi phương án tuỳ ý tới lúc nộp, rồi xem lại cả bài với lời thoại.
class ListeningSessionProvider extends ChangeNotifier {
  ListeningSessionProvider({ListeningService? service, String Function()? newAttempt})
      : _service = service ?? ListeningService(),
        _newAttempt = newAttempt ?? newAttemptId;

  final ListeningService _service;
  final String Function() _newAttempt;

  String _trackId = '';
  ViewState<ListeningSession> _session = const ViewState.idle();
  ListeningPhase _phase = ListeningPhase.prepare;
  final Map<String, int> _answers = {};
  int _index = 0;
  String _attemptId = '';
  bool _submitting = false;
  ListeningResult? _result;
  bool _disposed = false;

  ViewState<ListeningSession> get session => _session;
  ListeningPhase get phase => _phase;
  int get index => _index;
  bool get isSubmitting => _submitting;
  ListeningResult? get result => _result;
  Map<String, int> get answers => Map.unmodifiable(_answers);

  List<ListeningQuestion> get _questions => _session.valueOrNull?.questions ?? const [];
  int get total => _questions.length;
  bool get isLast => _index >= total - 1;

  ListeningQuestion? get current => _index < total ? _questions[_index] : null;
  int? get picked => switch (current) { final question? => _answers[question.id], null => null };

  /// Câu nào đã chọn phương án, cho hàng ô ở đầu phiên.
  List<bool> get answered => [for (final question in _questions) _answers.containsKey(question.id)];

  /// Mở bài nghe [trackId]: mỗi lần mở là một bộ câu hỏi mới.
  Future<void> start(String trackId) async {
    _trackId = trackId;
    _phase = ListeningPhase.prepare;
    _answers.clear();
    _index = 0;
    _result = null;
    _attemptId = _newAttempt();
    _session = const ViewState.loading();
    _notify();

    final loaded = await ViewState.guard(() => _service.start(trackId));
    if (_disposed || trackId != _trackId) return;
    _session = loaded;
    _notify();
  }

  void begin() {
    if (_session is! ViewData || total == 0) return;
    _phase = ListeningPhase.questions;
    _index = 0;
    _notify();
  }

  void pick(int choice) {
    final question = current;
    if (question == null || _phase != ListeningPhase.questions) return;
    _answers[question.id] = choice;
    _notify();
  }

  void next() => goTo(_index + 1);

  void previous() => goTo(_index - 1);

  /// Mở thẳng một câu; ngoài khoảng thì bỏ qua.
  void goTo(int index) {
    if (index < 0 || index >= total) return;
    _index = index;
    _notify();
  }

  /// Nộp bài. Lỗi thì giữ nguyên bài làm để nộp lại đúng lượt này; câu báo
  /// lỗi trả về cho màn hiện.
  Future<String?> submit() async {
    final session = _session.valueOrNull;
    if (session == null || _submitting) return null;
    if (_answers.isEmpty) return 'Bạn chưa trả lời câu nào nên bài chưa được nộp.';
    _submitting = true;
    _notify();

    final submitted = await ViewState.guard(
      () => _service.submit(_trackId, attemptId: _attemptId, seed: session.seed, answers: Map.of(_answers)),
    );
    if (_disposed) return null;
    _submitting = false;
    if (submitted.valueOrNull case final result?) {
      _result = result;
      _phase = ListeningPhase.result;
    }
    _notify();
    return submitted.errorOrNull;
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
