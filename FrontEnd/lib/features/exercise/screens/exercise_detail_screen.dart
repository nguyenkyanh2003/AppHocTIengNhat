import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/attempt_id.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/exercise.dart';
import '../providers/exercise_provider.dart';
import '../widgets/exercise_bottom_bar.dart';
import '../widgets/exercise_progress_bar.dart';
import '../widgets/exercise_question_card.dart';
import '../widgets/exercise_start_view.dart';
import '../widgets/exercise_submit_dialog.dart';

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  final Map<String, String> _userAnswers = {};
  final PageController _pageController = PageController();
  Timer? _timer;
  int _secondsElapsed = 0;
  int _currentQuestionIndex = 0;
  bool _isStarted = false;

  /// Luyện là mặc định; người học đổi sang Thi ở màn bắt đầu.
  ExerciseMode _mode = ExerciseMode.practice;

  bool get _practice => _mode == ExerciseMode.practice;

  /// Định danh lượt làm hiện tại, sinh khi bấm bắt đầu.
  ///
  /// Giữ nguyên suốt lượt: nộp bài lỗi mạng rồi bấm nộp lại vẫn là **một**
  /// lượt, nên server trả lại kết quả cũ thay vì chấm và cộng XP lần nữa.
  String _attemptId = newAttemptId();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadExercise();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadExercise() => context.read<ExerciseProvider>().loadDetail(widget.exerciseId);

  Exercise? get _exercise => context.read<ExerciseProvider>().detailOf(widget.exerciseId).valueOrNull;

  void _startExercise() {
    setState(() {
      _isStarted = true;
      // Lượt mới thì định danh mới — đây mới là "làm lại", khác với nộp lại.
      _attemptId = newAttemptId();
    });
    context.read<ExerciseProvider>().resetChecks();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // Luyện không hiện đồng hồ và không giới hạn giờ: chỉ ghi lại thời gian
      // làm bài để nộp, không dựng lại màn mỗi giây.
      if (_practice) {
        _secondsElapsed++;
        return;
      }
      setState(() => _secondsElapsed++);
      final limit = _exercise?.timeLimit ?? 0;
      if (limit > 0 && _secondsElapsed >= limit * 60) _submitExercise(timeUp: true);
    });
  }

  /// Nộp bài. Người học tự bấm nộp khi còn câu bỏ trống thì hỏi lại; hết giờ
  /// thì nộp luôn — không còn gì để hỏi, và đồng hồ vẫn chạy sẽ mở thêm một hộp
  /// thoại mỗi giây nếu cứ hỏi.
  Future<void> _submitExercise({bool timeUp = false}) async {
    final provider = context.read<ExerciseProvider>();
    final exercise = _exercise;
    if (provider.isSubmitting || exercise == null) return;

    if (timeUp) {
      _timer?.cancel();
    } else if (_userAnswers.isNotEmpty && _userAnswers.length < exercise.questions.length) {
      // Chưa trả lời câu nào thì không có gì để hỏi: provider báo ngay vì sao chưa nộp.
      final submit = await confirmPartialSubmit(
        context,
        answered: _userAnswers.length,
        total: exercise.questions.length,
      );
      if (!submit || provider.isSubmitting) return;
    }
    if (!mounted) return;
    // Bài rỗng thì provider từ chối ngay: đồng hồ chạy tiếp để người học làm bài.
    if (_userAnswers.isNotEmpty) _timer?.cancel();

    // Đúng sai do server chấm; lỗi thì giữ nguyên bài làm để nộp lại cùng lượt.
    final submitted = await provider.submit(
      widget.exerciseId,
      answers: Map.of(_userAnswers),
      timeSpent: _secondsElapsed,
      attemptId: _attemptId,
    );
    if (!mounted) return;

    if (submitted.valueOrNull case final result?) {
      // XP và chuỗi ngày trên trang chủ, hồ sơ cập nhật ngay, không chờ mở lại app.
      context.read<StreakProvider>().loadStreak();
      context.pushReplacement('/exercise/result/${result.id}');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(submitted.errorOrNull ?? 'Có lỗi xảy ra khi nộp bài'),
        backgroundColor: AppColors.errorStrong,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: ContentWidthLimit(
        child: AsyncView<Exercise>(
          state: context.watch<ExerciseProvider>().detailOf(widget.exerciseId),
          onRetry: _loadExercise,
          builder: (context, exercise) => _isStarted
              ? _buildExerciseScreen(exercise)
              : ExerciseStartView(
                  exercise: exercise,
                  mode: _mode,
                  onModeChanged: (mode) => setState(() => _mode = mode),
                  startExercise: _startExercise,
                ),
        ),
      ),
    );
  }

  /// Rời bài đang làm. Đã trả lời câu nào thì hỏi lại — bài làm chỉ nằm trong
  /// state của màn, thoát là mất sạch.
  ///
  /// Mở thẳng đường dẫn bài tập (dán link, tải lại trang trên web) thì không có
  /// gì để pop, nên lùi về danh sách bài tập chứ không để nút rời bài chết.
  Future<void> _leave() async {
    if (_userAnswers.isNotEmpty &&
        !await confirmLeaveExercise(context, answered: _userAnswers.length)) {
      return;
    }
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/exercise');
  }

  Widget _buildExerciseScreen(Exercise exercise) {
    final provider = context.watch<ExerciseProvider>();
    final minutes = _secondsElapsed ~/ 60;
    final seconds = _secondsElapsed % 60;
    final timeString =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return PopScope(
      // Nút Back của Android và của trình duyệt đi qua cùng cửa này với nút
      // rời bài, nên không có đường nào thoát mà mất bài trong im lặng.
      canPop: _userAnswers.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: SafeArea(
        child: Column(
          children: [
            ExerciseProgressBar(
                exercise: exercise,
                userAnswers: _userAnswers,
                currentIndex: _currentQuestionIndex,
                correct: _practice
                    ? exercise.questions.where((q) => provider.checkOf(q.id).valueOrNull?.isCorrect ?? false).length
                    : null,
                verdicts: _practice
                    ? [for (final q in exercise.questions) provider.checkOf(q.id).valueOrNull?.isCorrect]
                    : null,
                onClose: _leave,
                // Nhảy thẳng, không lướt qua từng trang ở giữa.
                onJump: _pageController.jumpToPage),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                // Chuyển câu bằng nút, không bằng quét ngang: quét nhầm lúc
                // đang chọn phương án sẽ nhảy câu.
                physics: const NeverScrollableScrollPhysics(),
                itemCount: exercise.questions.length,
                onPageChanged: (index) =>
                    setState(() => _currentQuestionIndex = index),
                itemBuilder: (context, index) => ExerciseQuestionCard(
                    question: exercise.questions[index],
                    index: index,
                    userAnswers: _userAnswers,
                    selectAnswer: _selectAnswer,
                    check: _practice ? provider.checkOf(exercise.questions[index].id) : null),
              ),
            ),
            ExerciseBottomBar(
                exercise: exercise,
                timeString: _practice ? null : timeString,
                pageController: _pageController,
                currentQuestionIndex: _currentQuestionIndex,
                isSubmitting: provider.isSubmitting,
                submitExercise: _submitExercise),
          ],
        ),
      ),
    );
  }

  /// Thi: đổi phương án tuỳ ý tới khi nộp. Luyện: lần chọn đầu được chấm ngay
  /// và khoá câu lại, nên bài nộp ở cuối chấm đúng những gì người học đã thấy.
  void _selectAnswer(String questionId, String answerId) {
    setState(() => _userAnswers[questionId] = answerId);
    if (_practice) {
      context
          .read<ExerciseProvider>()
          .checkAnswer(widget.exerciseId, questionId: questionId, answerId: answerId);
    }
  }
}
