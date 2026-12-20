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
  final _elapsed = ValueNotifier(0);
  bool _sealed = false;
  final _dialogs = ExerciseDialogs();
  int _currentQuestionIndex = 0;
  bool _isStarted = false;

  /// Luyện là mặc định; người học đổi sang Thi ở màn bắt đầu.
  ExerciseMode _mode = ExerciseMode.practice;

  bool get _practice => _mode == ExerciseMode.practice;

  /// Nộp lại sau lỗi mạng giữ nguyên mã lượt và đáp án để tránh cộng XP hai lần.
  late String _attemptId;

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
    _elapsed.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadExercise() => context.read<ExerciseProvider>().loadDetail(widget.exerciseId);

  Exercise? get _exercise => context.read<ExerciseProvider>().detailOf(widget.exerciseId).valueOrNull;

  void _startExercise() {
    setState(() {
      _isStarted = true;
      _elapsed.value = 0;
      _currentQuestionIndex = 0;
      _sealed = false;
      // Lượt mới thì định danh mới — đây mới là "làm lại", khác với nộp lại.
      _attemptId = newAttemptId();
    });
    context.read<ExerciseProvider>().resetChecks();
    _startTimer();
  }

  void _startTimer() {
    final limit = (_exercise?.timeLimit ?? 0) * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_practice || limit <= 0 || timer.tick < limit) {
        _elapsed.value = timer.tick;
      } else {
        timer.cancel();
        _elapsed.value = limit;
        _dialogs.dismiss();
        if (_userAnswers.isEmpty) {
          setState(() => _isStarted = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hết giờ. Bạn chưa chọn đáp án nào nên có thể bắt đầu lại.')),
          );
        } else {
          _submitExercise(timeUp: true);
        }
      }
    });
  }

  /// Tự bấm nộp khi còn câu bỏ trống thì hỏi lại. Hết giờ thì nộp luôn.
  Future<void> _submitExercise({bool timeUp = false}) async {
    final provider = context.read<ExerciseProvider>();
    final exercise = _exercise;
    if (provider.isSubmitting || exercise == null) return;

    if (!_sealed && !timeUp && _userAnswers.isNotEmpty && _userAnswers.length < exercise.questions.length) {
      final submit = await _dialogs.confirmPartialSubmit(
        context,
        answered: _userAnswers.length,
        total: exercise.questions.length,
      );
      if (!submit || _sealed || provider.isSubmitting) return;
    }
    if (!mounted) return;
    // Bài rỗng thì provider từ chối ngay: đồng hồ chạy tiếp để người học làm bài.
    if (_userAnswers.isNotEmpty) {
      _timer?.cancel();
      _sealed = true;
    }

    // Đúng sai do server chấm; lỗi thì giữ nguyên bài làm để nộp lại cùng lượt.
    final submitted = await provider.submit(
      widget.exerciseId,
      answers: Map.of(_userAnswers),
      timeSpent: _elapsed.value,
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

  /// Xác nhận trước khi bỏ bài dở. Mở bằng liên kết thì trở về danh sách.
  Future<void> _leave() async {
    if (context.read<ExerciseProvider>().isSubmitting) return;
    if (_userAnswers.isNotEmpty && !await _dialogs.confirmLeave(context, answered: _userAnswers.length)) return;
    if (!mounted) return;
    _timer?.cancel();
    context.canPop() ? context.pop() : context.go('/exercise');
  }

  Widget _buildExerciseScreen(Exercise exercise) {
    final provider = context.watch<ExerciseProvider>();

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
                    readOnly: _sealed,
                    check: _practice ? provider.checkOf(exercise.questions[index].id) : null),
              ),
            ),
            ExerciseBottomBar(
                exercise: exercise,
                clock: _practice ? null : _elapsed,
                sealed: _sealed,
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
    if (_sealed || !_isStarted || (_practice && context.read<ExerciseProvider>().isLocked(questionId))) return;
    setState(() => _userAnswers[questionId] = answerId);
    if (_practice) {
      context
          .read<ExerciseProvider>()
          .checkAnswer(widget.exerciseId, questionId: questionId, answerId: answerId);
    }
  }
}
