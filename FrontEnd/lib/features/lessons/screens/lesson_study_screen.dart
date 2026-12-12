import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/lesson.dart';
import '../models/lesson_emblem.dart';
import '../models/lesson_study_step.dart';
import '../providers/lesson_progress_provider.dart';
import '../providers/lesson_provider.dart';
import '../providers/lesson_study_session.dart';
import '../widgets/study/study_finish_step.dart';
import '../widgets/study/study_progress_header.dart';
import '../widgets/study/study_recap_card.dart';
import '../widgets/study/study_step_view.dart';

/// Phiên học một bài, chế độ tập trung: mỗi bước một việc, một nút đi tiếp.
///
/// Mở đầu → từng cảnh video → hội thoại → thẻ từ vựng → thẻ chữ Hán → kiểm
/// tra nhanh → hoàn thành (chỉ gồm phần bài thật sự có). [initialStep] cho phép mở thẳng
/// một bước từ lộ trình ở màn chi tiết.
class LessonStudyScreen extends StatefulWidget {
  const LessonStudyScreen({super.key, required this.lessonId, this.initialStep = 0});

  final String lessonId;
  final int initialStep;

  @override
  State<LessonStudyScreen> createState() => _LessonStudyScreenState();
}

class _LessonStudyScreenState extends State<LessonStudyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Bài vừa mở ở màn trước đã có sẵn: không tải lại.
      final lessons = context.read<LessonProvider>();
      if (!lessons.detailOf(widget.lessonId).hasData) lessons.loadLessonDetail(widget.lessonId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lessons = context.watch<LessonProvider>();
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: AsyncView<LessonDetail>(
          state: lessons.detailOf(widget.lessonId),
          onRetry: () => lessons.loadLessonDetail(widget.lessonId),
          builder: (context, detail) {
            return ChangeNotifierProvider(
              create: (_) => LessonStudySession(detail: detail, initialStep: widget.initialStep)..start(),
              child: const _StudyBody(),
            );
          },
        ),
      ),
    );
  }
}

class _StudyBody extends StatefulWidget {
  const _StudyBody();

  @override
  State<_StudyBody> createState() => _StudyBodyState();
}

class _StudyBodyState extends State<_StudyBody> {
  int? _xpBefore;
  int? _xpEarned;

  @override
  void initState() {
    super.initState();
    // Đọc số dư XP lúc bắt đầu để cuối bài hiện đúng số XP server đã cộng,
    // thay vì tự tính và có thể nói sai.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final streak = context.read<StreakProvider>();
      await streak.loadStreak();
      _xpBefore = streak.currentStreak?.totalXP;
    });
  }

  Future<void> _afterSaved(LessonStudySession session) async {
    if (!session.completion.hasData) return;
    final streak = context.read<StreakProvider>();
    final progress = context.read<LessonProgressProvider>();
    await Future.wait([streak.loadStreak(), progress.loadProgress(session.lessonId)]);
    final after = streak.currentStreak?.totalXP;
    if (mounted && _xpBefore != null && after != null) {
      setState(() => _xpEarned = (after - _xpBefore!).clamp(0, 1 << 30));
    }
  }

  Future<void> _continue(LessonStudySession session) async {
    await session.next();
    if (session.isFinished) await _afterSaved(session);
  }

  void _leave(LessonStudySession session) {
    context.read<LessonProgressProvider>().loadProgress(session.lessonId);
    context.pop();
  }

  Future<void> _close(LessonStudySession session) async {
    if (session.index == 0 || session.isFinished) return _leave(session);
    final leave = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rời bài học?'),
        content: const Text('Những thẻ bạn đã bấm "Đã nhớ" vẫn được lưu. Lần sau bạn có thể học tiếp bài này.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Học tiếp')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Rời bài')),
        ],
      ),
    );
    if (leave == true && mounted) _leave(session);
  }

  void _showMessage(LessonStudySession session) {
    final message = session.consumeMessage();
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Chỉ bước video **có nội dung học kèm** (lời thoại, bảng từ) mới cần khung
  /// rộng để khung học nằm cạnh video. Video không có gì kèm đứng một mình
  /// trong khung đọc như các bước khác, để dòng hướng dẫn thẳng hàng với video.
  double _contentWidth(LessonStudySession session) {
    final step = session.step;
    final video = step.kind == StudyStepKind.video ? session.detail.lesson.videos[step.videoIndex!] : null;
    return video != null && video.hasStudyContent ? AppContentWidth.detail : AppContentWidth.reading;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<LessonStudySession>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showMessage(session);
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(session);
      },
      child: Column(
        children: [
          StudyProgressHeader(steps: session.steps, index: session.index, onClose: () => _close(session)),
          Expanded(
            child: SingleChildScrollView(
              child: ContentPane(
                maxWidth: _contentWidth(session),
                child: AnimatedSwitcher(
                  duration: MediaQuery.of(context).disableAnimations ? Duration.zero : AppDurations.normal,
                  child: KeyedSubtree(
                    key: ValueKey(session.index),
                    child: session.isFinished ? _finish(session) : StudyStepView(session: session),
                  ),
                ),
              ),
            ),
          ),
          if (!session.isFinished) _bottomBar(session),
        ],
      ),
    );
  }

  Widget _finish(LessonStudySession session) => StudyFinishStep(
        completion: session.completion,
        kicker: 'Bài ${session.detail.lesson.order} · ${session.detail.lesson.displayTitle}',
        stamp: lessonEmblem(session.detail.lesson),
        xpEarned: _xpEarned,
        learnedWords: session.learnedCount,
        totalWords: session.detail.words.length,
        learnedKanji: session.learnedKanjiCount,
        totalKanji: session.detail.kanjis.length,
        quizCorrect: session.correctAnswers,
        quizTotal: session.quiz.length,
        recap: StudyRecapCard(
          goals: session.detail.lesson.canDoGoals,
          words: [for (final w in session.detail.words) '${w.word} · ${w.meaning}'],
          kanji: [for (final k in session.detail.kanjis) k.character],
        ),
        onRetry: () async {
          await session.complete();
          await _afterSaved(session);
        },
        onExercises: () => context.pushReplacement(Uri(
          path: '/exercise',
          queryParameters: {'lessonId': session.lessonId, 'lessonTitle': session.detail.lesson.displayTitle},
        ).toString()),
        onDone: () => _leave(session),
      );

  Widget _bottomBar(LessonStudySession session) {
    final nextIsFinish = session.steps[session.index + 1].kind == StudyStepKind.finish;
    final label = session.index == 0
        ? 'Bắt đầu học'
        : !session.canContinue
            ? 'Trả lời hết để tiếp tục'
            : nextIsFinish
                ? 'Hoàn thành bài học'
                : 'Tiếp tục';

    return ContentPane(
      maxWidth: _contentWidth(session),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, AppSpacing.xl),
      child: Row(
        children: [
          if (session.index > 0) ...[
            CozySquareButton(icon: CozyIcon.arrowLeft, tooltip: 'Bước trước', onPressed: session.back),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: CozyPrimaryButton(
              label: label,
              height: 56,
              trailingIcon: nextIsFinish || !session.canContinue ? null : CozyIcon.arrowRight,
              leadingIcon: nextIsFinish ? CozyIcon.flag : null,
              onPressed: session.canContinue ? () => _continue(session) : null,
            ),
          ),
        ],
      ),
    );
  }
}
