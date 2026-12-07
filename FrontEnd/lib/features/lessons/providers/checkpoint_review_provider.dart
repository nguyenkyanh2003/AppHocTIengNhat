import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../../vocabulary/services/vocabulary_service.dart';
import '../models/course_checkpoint.dart';
import '../models/quick_quiz.dart';
import '../services/checkpoint_progress_service.dart';
import '../services/lesson_service.dart';

/// Một lượt ôn ở chặng ôn trên lộ trình: nạp từ của cả nhóm bài, hỏi mười câu
/// chọn nghĩa, chấm, lưu chặng đã qua và đưa từ sai vào lịch ôn.
///
/// Sống cùng màn ôn (tạo khi mở, huỷ khi đóng).
class CheckpointReviewProvider extends ChangeNotifier {
  CheckpointReviewProvider({
    required this.lessonIds,
    required this.userKey,
    LessonService? lessons,
    VocabularyService? vocabulary,
    CheckpointProgressService? progress,
    void Function(List<Vocabulary>)? shuffle,
  })  : _lessons = lessons ?? LessonService(),
        _vocabulary = vocabulary ?? VocabularyService(),
        _progress = progress ?? CheckpointProgressService(),
        _shuffle = shuffle;

  /// Các bài của chặng, theo thứ tự; bài cuối là khoá của chặng.
  final List<String> lessonIds;
  final String userKey;
  final LessonService _lessons;
  final VocabularyService _vocabulary;
  final CheckpointProgressService _progress;
  final void Function(List<Vocabulary>)? _shuffle;

  ViewState<List<QuizQuestion>> _quiz = const ViewState.idle();
  List<Vocabulary> _words = const [];
  final Map<int, int> _answers = {};
  bool _finished = false;
  ViewState<void> _saved = const ViewState.idle();
  ViewState<int> _reviewAdd = const ViewState.idle();
  final Set<String> _inReview = {};
  bool _disposed = false;

  ViewState<List<QuizQuestion>> get quiz => _quiz;
  List<QuizQuestion> get questions => _quiz.valueOrNull ?? const [];

  int? answerOf(int question) => _answers[question];
  bool get allAnswered => questions.isNotEmpty && _answers.length == questions.length;
  int get correctCount => _answers.entries.where((entry) => questions[entry.key].isCorrect(entry.value)).length;
  int get required => checkpointRequired(questions.length);

  bool get isFinished => _finished;
  bool get passed => _finished && correctCount >= required;

  /// Lưu chặng đã qua; lỗi thì màn báo và cho bấm lại.
  ViewState<void> get saved => _saved;

  /// Từ trả lời sai, theo thứ tự câu.
  List<Vocabulary> get missed => [
        for (final entry in _answers.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
          if (!questions[entry.key].isCorrect(entry.value)) questions[entry.key].word,
      ];

  ViewState<int> get reviewAdd => _reviewAdd;

  Future<void> load() async {
    _quiz = const ViewState.loading();
    _notify();
    _quiz = await ViewState.guard(() async {
      final details = await Future.wait(lessonIds.map(_lessons.detail));
      _words = [for (final detail in details) ...detail.words];
      return _build();
    });
    _notify();
  }

  List<QuizQuestion> _build() => buildCheckpointQuiz(_words, shuffle: _shuffle);

  /// Trả lời một câu; mỗi câu chỉ trả lời một lần.
  void answer(int question, int choice) {
    if (_finished || _answers.containsKey(question) || question >= questions.length) return;
    _answers[question] = choice;
    _notify();
  }

  /// Chấm lượt ôn. Qua chặng thì lưu ngay.
  Future<void> finish() async {
    if (!allAnswered || _finished) return;
    _finished = true;
    _notify();
    if (passed) await saveProgress();
  }

  Future<void> saveProgress() async {
    if (!passed || _saved.isLoading) return;
    _saved = const ViewState.loading();
    _notify();
    _saved = await ViewState.guard(() => _progress.markPassed(userKey, lessonIds.last));
    _notify();
  }

  /// Ôn lượt mới với bộ câu trộn lại từ cùng các từ.
  void restart() {
    _answers.clear();
    _finished = false;
    _saved = const ViewState.idle();
    _reviewAdd = const ViewState.idle();
    _inReview.clear();
    _quiz = ViewState.data(_build());
    _notify();
  }

  /// Đưa từ sai vào lịch ôn (thẻ hộp 1). Từ đã thêm trong lượt này không gửi lại.
  Future<void> addMissedToReview() async {
    final words = missed;
    if (_reviewAdd.isLoading || words.isEmpty) return;
    _reviewAdd = const ViewState.loading();
    _notify();

    for (final word in words) {
      if (_inReview.contains(word.id)) continue;
      final added = await ViewState.guard(() => _vocabulary.markAsLearned(word.id));
      if (_disposed) return;
      if (added.errorOrNull != null) {
        _reviewAdd = ViewState.failure('Chưa thêm được「${word.word}」vào lịch ôn. Kiểm tra kết nối rồi bấm lại.');
        _notify();
        return;
      }
      _inReview.add(word.id);
    }
    _reviewAdd = ViewState.data(words.length);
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
