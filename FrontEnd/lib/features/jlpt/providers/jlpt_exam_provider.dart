import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/state/detail_state.dart';
import '../../../core/state/view_state.dart';
import '../../../core/utils/attempt_id.dart';
import '../models/jlpt_models.dart';
import '../services/jlpt_draft_store.dart';
import '../services/jlpt_service.dart';

/// Một lượt thi: đề, đồng hồ đếm ngược, bài làm, nộp bài và đáp án sau khi nộp.
///
/// Bài làm dở được lưu nháp trên máy sau mỗi lần chọn đáp án, nên lỡ thoát ra
/// (nút Back, cuộc gọi đến, app bị tắt) thì mở lại đề là làm tiếp đúng lượt đó.
class JLPTExamProvider extends ChangeNotifier {
  /// App truyền [LocalJlptDraftStore] để nháp còn sau khi tắt app; mặc định
  /// chỉ giữ trong bộ nhớ, đủ cho test và cho việc rời màn rồi quay lại.
  JLPTExamProvider({JLPTService? service, JlptDraftStore? drafts})
      : _service = service ?? JLPTService(),
        _drafts = drafts ?? MemoryJlptDraftStore();

  final JLPTService _service;
  final JlptDraftStore _drafts;
  late final _exam = DetailState<JLPTExamDetail>(idOf: (exam) => exam.id, onChanged: _notify);

  /// Số giây còn lại. Tách khỏi `notifyListeners` để mỗi nhịp đồng hồ chỉ vẽ lại
  /// ô giờ, không dựng lại cả đề.
  final ValueNotifier<int> clock = ValueNotifier(0);

  /// Khoá câu (`moji-0`, `dokkai-1-2`...) → lựa chọn 0–3.
  final Map<String, int> _answers = {};
  Timer? _timer;
  bool _started = false;
  bool _submitting = false;
  int _restored = 0;
  JLPTSubmitResult? _result;
  ViewState<List<JLPTQuestion>> _solutions = const ViewState.idle();
  bool _disposed = false;
  int _generation = 0;
  String? _activeExamId;

  // Mở lại đúng đề đang nộp phải chờ kết quả ghi nháp của lượt đó.
  final _pendingSubmissions = <String, Future<ViewState<JLPTSubmitResult>>>{};

  /// Định danh lượt thi, sinh khi mở đề. Nộp lại sau lỗi mạng dùng lại đúng ID
  /// này nên không bị chấm hai lần; mở đề lần nữa là một lượt thi mới, trừ khi
  /// đang có nháp của đề đó.
  String _attemptId = newAttemptId();

  ViewState<JLPTExamDetail> examOf(String id) => _exam.of(id);
  Map<String, int> get answers => Map.unmodifiable(_answers);
  int get answeredCount => _answers.length;
  int get secondsLeft => clock.value;
  bool get isSubmitting => _submitting;
  bool get hasSubmitted => _result != null;
  JLPTSubmitResult? get result => _result;

  /// Đồng hồ đã về 0 mà bài chưa nộp.
  bool get timeUp => _started && clock.value <= 0 && _result == null;

  /// Còn được chọn đáp án: đề đang chạy giờ, chưa nộp và không đang gửi đi.
  ///
  /// Hết giờ hay đang nộp thì bài làm đã chốt: đổi lựa chọn lúc này sẽ lệch với
  /// bộ đáp án vừa gửi đi chấm, còn chọn câu đầu tiên sau khi hết giờ sẽ kích
  /// hoạt thu bài. Nộp lỗi thì nộp lại đúng bộ đáp án đã chốt.
  bool get canAnswer => _started && !_submitting && _result == null && clock.value > 0;

  /// Đang làm dở: đã chọn ít nhất một câu và chưa nộp. Rời màn lúc này phải hỏi lại.
  bool get hasUnsavedWork => _answers.isNotEmpty && _result == null;

  /// Đáp án theo thứ tự câu trong đề; rỗng khi chưa nộp hoặc chưa tải được.
  List<JLPTQuestion> get solutions => _solutions.valueOrNull ?? const [];

  /// Số câu vừa khôi phục từ nháp ở lần mở đề gần nhất; đọc một lần rồi về 0,
  /// để màn chỉ báo "đã khôi phục" đúng một lần.
  int takeRestoredCount() {
    final count = _restored;
    _restored = 0;
    return count;
  }

  /// Mở đề [id]. Có nháp của đề này thì làm tiếp lượt đó (bài làm, mã lượt thi,
  /// thời gian còn lại); không có thì là một lượt thi mới.
  Future<void> loadExam(String id) async {
    final generation = ++_generation;
    _activeExamId = id;
    _timer?.cancel();
    _started = false;
    _submitting = false;
    clock.value = 0;
    _attemptId = newAttemptId();
    _answers.clear();
    _restored = 0;
    _result = null;
    _solutions = const ViewState.idle();

    await _exam.load(id, () async {
      final pending = _pendingSubmissions[id];
      if (pending != null) await pending;
      return _service.detail(id);
    });
    if (generation != _generation || _disposed) return;
    final exam = _exam.of(id).valueOrNull;
    if (exam == null) return;
    final fullTime = exam.timeLimit * 60;
    clock.value = fullTime;

    final draft = await _drafts.read(id);
    if (generation != _generation || _disposed) return;
    if (draft != null) {
      // Đề có thể đã được sửa sau khi lưu nháp: chỉ nhận lại câu còn trong đề.
      final keys = exam.answerKeys.toSet();
      _answers.addAll({
        for (final entry in draft.answers.entries)
          if (keys.contains(entry.key)) entry.key: entry.value,
      });
      _attemptId = draft.attemptId;
      clock.value = draft.secondsLeft.clamp(0, fullTime);
      _restored = _answers.length;
    }
    _startClock();
    _notify();
  }

  /// Bỏ bài làm dở, làm lại đề từ đầu như một lượt thi mới.
  Future<void> restart() async {
    final exam = _exam.state.valueOrNull;
    if (exam == null || _result != null || _submitting) return;
    _generation++;
    _answers.clear();
    _attemptId = newAttemptId();
    _restored = 0;
    clock.value = exam.timeLimit * 60;
    _startClock();
    _notify();
    await _drafts.remove(exam.id);
  }

  void _startClock() {
    _timer?.cancel();
    _started = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (clock.value <= 0) {
      _timer?.cancel();
      return;
    }
    clock.value -= 1;
    if (clock.value == 0) {
      _timer?.cancel();
      // Hết giờ là đổi trạng thái của cả màn (nút nộp, ô giờ), không chỉ ô giờ.
      _notify();
    }
    // Thời gian còn lại cũng là một phần của nháp, nhưng không cần ghi mỗi giây.
    if (clock.value % 15 == 0) unawaited(saveDraft());
  }

  /// Hết giờ, đang nộp hay nộp rồi thì bài làm khoá lại (xem [canAnswer]).
  void setAnswer(String key, int choice) {
    if (!canAnswer) return;
    _answers[key] = choice;
    _notify();
    unawaited(saveDraft());
  }

  /// Rời màn thi: dừng đồng hồ và ghi nháp, để mở lại đề là làm tiếp đúng chỗ này.
  Future<void> pause({String? examId}) async {
    // Màn cũ có thể bị huỷ sau khi hiệu ứng chuyển sang đề khác đã bắt đầu.
    if (examId != null && examId != _activeExamId) return;
    _timer?.cancel();
    // Rời màn lúc đang tải: kết quả đọc nháp về muộn không được bật lại đồng hồ.
    if (!_started) _generation++;
    _started = false;
    await saveDraft();
  }

  /// Ghi bài đang làm xuống máy. Chưa chọn câu nào hoặc đã nộp thì không có gì để giữ.
  Future<void> saveDraft() async {
    final exam = _exam.state.valueOrNull;
    if (exam == null || !hasUnsavedWork) return;
    await _drafts.write(JlptExamDraft(
      examId: exam.id,
      attemptId: _attemptId,
      answers: Map.of(_answers),
      secondsLeft: clock.value,
      savedAt: DateTime.now(),
    ));
  }

  /// Nộp bài đang làm; trả `null` khi xong (kèm tải đáp án), hoặc câu báo lỗi
  /// để màn hiện — bài làm giữ nguyên để nộp lại với cùng lượt thi.
  Future<String?> submit() async {
    final exam = _exam.state.valueOrNull;
    if (exam == null || !_started || _result != null || _submitting) return null;
    // Server không nhận bài nộp rỗng (chưa làm gì thì không có XP): báo ngay,
    // không gửi đi rồi mới nhận lỗi.
    if (_answers.isEmpty) {
      return timeUp
          ? 'Đã hết giờ mà chưa có câu nào được chọn nên không có bài để nộp.'
          : 'Bạn chưa chọn đáp án nào nên bài chưa được nộp.';
    }
    final generation = _generation;
    final attempt = _attemptId;
    _submitting = true;
    final request = ViewState.guard(() async {
      final result = await _service.submit(
        exam.id,
        attemptId: attempt,
        answers: Map.of(_answers),
        timeSpent: exam.timeLimit * 60 - clock.value,
      );
      final draft = await _drafts.read(exam.id);
      if (draft?.attemptId == attempt) await _drafts.remove(exam.id);
      return result;
    });
    _pendingSubmissions[exam.id] = request;
    _notify();
    final submitted = await request;
    if (_pendingSubmissions[exam.id] == request) _pendingSubmissions.remove(exam.id);
    if (generation != _generation || _disposed) return null;
    _submitting = false;
    if (submitted case ViewData(:final value)) {
      _result = value;
      _timer?.cancel();
      _solutions = const ViewState.loading();
      _notify();
      final solutions = await ViewState.guard(() => _service.solutions(exam.id));
      if (generation != _generation || _disposed) return null;
      _solutions = solutions;
    }
    _notify();
    return submitted.errorOrNull;
  }

  /// Đăng xuất: dừng đồng hồ, bỏ lượt thi đang mở và mọi nháp trên máy.
  void clear() {
    _generation++;
    _activeExamId = null;
    _pendingSubmissions.clear();
    _submitting = false;
    _timer?.cancel();
    _started = false;
    _answers.clear();
    _restored = 0;
    _result = null;
    _solutions = const ViewState.idle();
    clock.value = 0;
    _exam.clear();
    unawaited(_drafts.clear());
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    clock.dispose();
    super.dispose();
  }
}
