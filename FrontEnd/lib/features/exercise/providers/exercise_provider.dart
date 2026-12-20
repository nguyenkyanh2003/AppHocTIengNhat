import 'package:flutter/foundation.dart';

import '../../../core/state/detail_state.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/models/xp_reward.dart';
import '../models/exercise.dart';
import '../services/exercise_service.dart';

/// Luyện tập: danh sách bài tập, đề đang làm, nộp bài, lịch sử và kết quả.
class ExerciseProvider extends ChangeNotifier {
  ExerciseProvider({ExerciseService? service}) : _service = service ?? ExerciseService();

  final ExerciseService _service;
  ViewState<List<Exercise>> _exercises = const ViewState.idle();
  int _listGeneration = 0;
  int _attemptGeneration = 0;
  late final _detail = DetailState<Exercise>(idOf: (exercise) => exercise.id, onChanged: _notify);
  late final _result = DetailState<ExerciseResult>(idOf: (result) => result.id, onChanged: _notify);
  late final _history = PagedList<ExerciseResult>(onChanged: _notify);
  ({String resultId, XpReward reward})? _lastReward;
  final Map<String, ViewState<AnswerCheck>> _checks = {};
  final Map<String, ViewState<int>> _reviewAdds = {};
  bool _submitting = false;
  bool _disposed = false;

  ViewState<List<Exercise>> get exercises => _exercises;
  ViewState<List<ExerciseResult>> get history => _history.state;
  bool get hasMoreHistory => _history.hasMore;
  bool get isLoadingMoreHistory => _history.isLoadingMore;
  String? get loadMoreHistoryError => _history.loadMoreError;
  bool get isSubmitting => _submitting;

  ViewState<Exercise> detailOf(String id) => _detail.of(id);
  ViewState<ExerciseResult> resultOf(String id) => _result.of(id);

  /// Câu [questionId] đã được chấm ở chế độ Luyện chưa; `idle` là chưa chọn.
  ViewState<AnswerCheck> checkOf(String questionId) => _checks[questionId] ?? const ViewState.idle();

  /// Câu đã chấm (hoặc đang chấm) thì khoá: chỉ lần chọn đầu tiên được tính,
  /// đúng như lần nộp ở cuối bài sẽ chấm. Chấm lỗi thì mở lại để chọn lại.
  bool isLocked(String questionId) => switch (checkOf(questionId)) {
        ViewLoading() || ViewData() => true,
        _ => false,
      };

  /// XP lượt vừa nộp nhận được, cho màn kết quả mở ngay sau đó. Server chỉ trả
  /// XP trong phản hồi nộp bài, nên mở lại một kết quả cũ thì không có.
  XpReward? rewardOf(String resultId) => _lastReward?.resultId == resultId ? _lastReward?.reward : null;

  /// Đã đưa câu sai của kết quả này vào lịch ôn chưa; giá trị là số thẻ mới thêm.
  ViewState<int> reviewAddOf(String resultId) => _reviewAdds[resultId] ?? const ViewState.idle();

  /// Bài tập của một bài học, hoặc mọi bài tập khi không có [lessonId].
  Future<void> loadExercises({String? lessonId}) async {
    final generation = ++_listGeneration;
    _exercises = const ViewState.loading();
    _notify();

    final result = await ViewState.guard(() => lessonId == null ? _service.listAll() : _service.listByLesson(lessonId));
    if (generation != _listGeneration) return;
    _exercises = result;
    _notify();
  }

  Future<void> loadDetail(String id) => _detail.load(id, () => _service.detail(id));

  Future<void> loadResult(String id) => _result.load(id, () => _service.result(id));

  Future<void> loadHistory() => _history.load((page) => _service.history(page: page));

  Future<void> loadMore() => _history.loadMore();

  /// Nộp bài; kết quả (hoặc câu báo lỗi) trả về cho màn chuyển trang. Lỗi thì
  /// người học giữ nguyên bài làm và nộp lại với cùng [attemptId].
  Future<ViewState<ExerciseResult>> submit(
    String exerciseId, {
    required Map<String, String> answers,
    required int timeSpent,
    required String attemptId,
  }) async {
    if (_submitting) return const ViewState.failure('Bài làm đang được nộp.');
    // Server không nhận bài nộp rỗng (chưa làm gì thì không có XP): báo ngay,
    // không gửi đi rồi mới nhận lỗi.
    if (answers.isEmpty) return const ViewState.failure('Bạn chưa trả lời câu nào nên bài chưa được nộp.');
    _submitting = true;
    _notify();

    final result = await ViewState.guard(
      () => _service.submit(exerciseId, answers: answers, timeSpent: timeSpent, attemptId: attemptId),
    );
    if (result.valueOrNull case ExerciseResult(:final id, xp: final reward?)) {
      _lastReward = (resultId: id, reward: reward);
    }
    if (result.hasData) {
      // Danh sách còn mở phía sau: quay lại là thấy lượt vừa nộp, không phải tải lại.
      _exercises = _exercises.map(
        (list) => [for (final item in list) item.id == exerciseId ? item.withOneMoreAttempt() : item],
      );
    }
    _submitting = false;
    _notify();
    if (result.hasData && _history.state is! ViewIdle) _history.reload();
    return result;
  }

  /// Chấm một câu ở chế độ Luyện. Câu đã khoá thì bỏ qua lần chọn sau.
  Future<void> checkAnswer(String exerciseId, {required String questionId, required String answerId}) async {
    if (isLocked(questionId)) return;
    final generation = _attemptGeneration;
    _checks[questionId] = const ViewState.loading();
    _notify();

    final result = await ViewState.guard(
      () => _service.check(exerciseId, questionId: questionId, answerId: answerId),
    );
    // Lượt mới có thể đang chấm lại chính câu này.
    if (generation != _attemptGeneration) return;
    _checks[questionId] = result;
    _notify();
  }

  /// Đưa các câu chưa đúng của một kết quả vào lịch ôn. Lỗi thì bấm lại được.
  Future<void> addMissedToReview(String resultId) async {
    if (reviewAddOf(resultId) case ViewLoading() || ViewData()) return;
    _reviewAdds[resultId] = const ViewState.loading();
    _notify();

    final result = await ViewState.guard(() => _service.addMissedToReview(resultId));
    // Đăng xuất trong lúc chờ đã xoá bảng này.
    if (!_reviewAdds.containsKey(resultId)) return;
    _reviewAdds[resultId] = result;
    _notify();
  }

  /// Bắt đầu lượt mới: quên các câu đã chấm của lượt trước.
  void resetChecks() {
    _attemptGeneration++;
    _checks.clear();
    _notify();
  }

  /// Về trạng thái chưa tải (đăng xuất).
  void clear() {
    _listGeneration++;
    _attemptGeneration++;
    _exercises = const ViewState.idle();
    _lastReward = null;
    _checks.clear();
    _reviewAdds.clear();
    _detail.clear();
    _result.clear();
    _history.clear();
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
