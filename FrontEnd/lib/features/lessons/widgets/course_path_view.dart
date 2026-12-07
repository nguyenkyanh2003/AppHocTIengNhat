import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/course_checkpoint.dart';
import '../models/course_path.dart';
import '../models/lesson.dart';
import '../models/lesson_study_step.dart';

/// Lộ trình một trình độ, vẽ thành một con đường dọc.
///
/// Mỗi bài là một chặng trên một đường kẻ liền: đoạn đường phía trên một chặng
/// đã xong được tô, nên người học thấy đường đầy dần lên thay vì phải đọc một
/// con số phần trăm. Chỉ **một** chặng là khối có nền — chặng nên học tiếp — để
/// câu "giờ học gì" được trả lời trước mọi câu khác.
///
/// Các chặng còn lại là chữ trên nền trang, không phải thẻ: ba mươi thẻ cùng cỡ
/// xếp dọc thì không thẻ nào còn nổi.
class CoursePathView extends StatelessWidget {
  const CoursePathView({
    super.key,
    required this.path,
    required this.onOpen,
    required this.onBrowseAll,
    this.onOpenCheckpoint,
  });

  final CoursePath path;
  final ValueChanged<Lesson> onOpen;
  final VoidCallback onBrowseAll;

  /// Mở một chặng ôn; `null` thì lộ trình không vẽ chặng ôn.
  final ValueChanged<CourseCheckpoint>? onOpenCheckpoint;

  @override
  Widget build(BuildContext context) {
    // Chặng ôn đứng ngay sau bài cuối nhóm của nó.
    final checkpointAfter = onOpenCheckpoint == null
        ? const <String, CourseCheckpoint>{}
        : {for (final checkpoint in path.checkpoints) checkpoint.key: checkpoint};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(path: path, onBrowseAll: onBrowseAll),
        AppGap.lg,
        for (final (index, step) in path.steps.indexed) ...[
          _Step(
            step: step,
            isFirst: index == 0,
            isLast: index == path.steps.length - 1 && !checkpointAfter.containsKey(step.lesson.id),
            afterDone: index > 0 && path.steps[index - 1].isDone,
            onOpen: () => onOpen(step.lesson),
          ),
          if (checkpointAfter[step.lesson.id] case final checkpoint?)
            _CheckpointStep(
              checkpoint: checkpoint,
              isLast: index == path.steps.length - 1,
              onOpen: () => onOpenCheckpoint!(checkpoint),
            ),
        ],
      ],
    );
  }
}

/// Chặng ôn: một mốc nhỏ hơn trên cùng đường kẻ, ôn lại từ của nhóm bài vừa qua.
///
/// Chặng sẵn sàng có viền đất nung để được nhìn thấy, nhưng không có nền như
/// bài đang học: câu "giờ học gì" vẫn chỉ có một câu trả lời.
class _CheckpointStep extends StatelessWidget {
  const _CheckpointStep({required this.checkpoint, required this.isLast, required this.onOpen});

  final CourseCheckpoint checkpoint;
  final bool isLast;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final allDone = checkpoint.state != CheckpointState.upcoming;

    final (state, meta) = switch (checkpoint.state) {
      CheckpointState.done => ('đã qua', 'Đã qua · ôn lại lúc nào cũng được'),
      CheckpointState.ready => ('nên ôn bây giờ', 'Đã học xong nhóm bài · $checkpointQuestions câu chọn nghĩa'),
      CheckpointState.upcoming => ('nên làm sau bài ${checkpoint.lastOrder}', 'Nên làm sau bài ${checkpoint.lastOrder}'),
    };
    final (fill, border, ink) = switch (checkpoint.state) {
      CheckpointState.done => (calm.green, calm.green, calm.onGreen),
      CheckpointState.ready => (calm.card, calm.today, calm.today),
      CheckpointState.upcoming => (calm.card, calm.cardBorder, calm.textSecondary),
    };

    Widget segment({required bool visible}) => Expanded(
          child: visible
              ? Align(
                  child: SizedBox(
                    width: 2,
                    height: double.infinity,
                    child: ColoredBox(color: allDone ? calm.sage : calm.cardBorder),
                  ),
                )
              : const SizedBox.shrink(),
        );

    return Semantics(
      button: true,
      label: 'Chặng ôn ${checkpoint.rangeLabel}, $state',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  segment(visible: true),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                      border: Border.all(color: border, width: checkpoint.isReady ? 3 : 2),
                    ),
                    child: Icon(checkpoint.isDone ? Icons.check : Icons.replay_rounded, size: 14, color: ink),
                  ),
                  segment(visible: !isLast),
                ],
              ),
            ),
            AppGap.sm,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Material(
                  color: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll,
                    side: checkpoint.isReady ? BorderSide(color: calm.today, width: 1.5) : BorderSide.none,
                  ),
                  child: InkWell(
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Ôn lại ${checkpoint.rangeLabel}',
                              style: textTheme.titleSmall?.copyWith(color: calm.textPrimary, fontWeight: FontWeight.w700)),
                          AppGap.xs,
                          Text(meta, style: textTheme.bodySmall?.copyWith(color: calm.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trình độ, số bài đã xong và đường dẫn sang danh sách đầy đủ.
class _Header extends StatelessWidget {
  const _Header({required this.path, required this.onBrowseAll});

  final CoursePath path;
  final VoidCallback onBrowseAll;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                path.isFinished
                    ? 'Đã học xong ${path.level}'
                    : 'Lộ trình ${path.level}',
                style: textTheme.headlineSmall,
              ),
            ),
            Flexible(
              child: Text(
                '${path.doneCount}/${path.total} bài',
                textAlign: TextAlign.end,
                style: textTheme.bodySmall,
              ),
            ),
          ],
        ),
        AppGap.md,
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: path.progress),
            duration: reduceMotion ? Duration.zero : AppDurations.slow,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: calm.cardBorder,
              valueColor: AlwaysStoppedAnimation(calm.sage),
            ),
          ),
        ),
        AppGap.sm,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onBrowseAll,
            child: const Text('Tìm bài theo chủ đề'),
          ),
        ),
      ],
    );
  }
}

/// Một chặng: đường kẻ, mốc, rồi tên bài.
class _Step extends StatelessWidget {
  const _Step({
    required this.step,
    required this.isFirst,
    required this.isLast,
    required this.afterDone,
    required this.onOpen,
  });

  final CourseStep step;
  final bool isFirst;
  final bool isLast;

  /// Chặng ngay trước đã xong, nên nửa đường phía trên mốc này được tô.
  final bool afterDone;

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final label = switch (step.state) {
      CourseStepState.done => 'đã xong',
      CourseStepState.current => 'đang học',
      CourseStepState.todo => 'chưa học',
    };

    return Semantics(
      button: true,
      label: 'Bài ${step.lesson.order}: ${step.lesson.displayTitle}, $label',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Rail(
              step: step,
              isFirst: isFirst,
              isLast: isLast,
              afterDone: afterDone,
            ),
            AppGap.sm,
            Expanded(child: _Body(step: step, onOpen: onOpen)),
          ],
        ),
      ),
    );
  }
}

/// Đường kẻ dọc và mốc của một chặng.
class _Rail extends StatelessWidget {
  const _Rail({
    required this.step,
    required this.isFirst,
    required this.isLast,
    required this.afterDone,
  });

  final CourseStep step;
  final bool isFirst;
  final bool isLast;
  final bool afterDone;

  static const double _width = 36;
  static const double _node = 28;
  static const double _line = 2;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);

    Widget segment({required bool visible, required bool filled}) => Expanded(
          child: visible
              ? Align(
                  child: SizedBox(
                    width: _line,
                    height: double.infinity,
                    child: ColoredBox(
                        color: filled ? calm.sage : calm.cardBorder),
                  ),
                )
              : const SizedBox.shrink(),
        );

    return SizedBox(
      width: _width,
      child: Column(
        children: [
          segment(visible: !isFirst, filled: afterDone),
          _Node(step: step, size: _node),
          segment(visible: !isLast, filled: step.isDone),
        ],
      ),
    );
  }
}

/// Mốc của một chặng: dấu tích khi đã xong, vòng đất nung ở chặng đang học,
/// vòng rỗng kèm số bài khi chưa học.
class _Node extends StatelessWidget {
  const _Node({required this.step, required this.size});

  final CourseStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    final (fill, border, ink) = switch (step.state) {
      CourseStepState.done => (calm.green, calm.green, calm.onGreen),
      // Cùng vòng đất nung với ô "hôm nay" trên lịch tuần ở Trang chủ.
      CourseStepState.current => (calm.card, calm.today, calm.today),
      CourseStepState.todo => (calm.card, calm.cardBorder, calm.textSecondary),
    };

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: step.isCurrent ? 3 : 2),
      ),
      child: step.isDone
          ? Icon(Icons.check, size: 16, color: ink)
          : Text(
              '${step.lesson.order}',
              style: textTheme.labelMedium
                  ?.copyWith(color: ink, fontWeight: FontWeight.w700),
            ),
    );
  }
}

/// Tên bài và dòng phụ của một chặng.
class _Body extends StatelessWidget {
  const _Body({required this.step, required this.onOpen});

  final CourseStep step;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final minutes = estimateLessonMinutes(step.lesson);
    final meta = step.isCurrent
        ? 'Học tiếp · $minutes phút'
        : '${step.lesson.level} · $minutes phút';

    final content = Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            step.lesson.displayTitle,
            style: textTheme.titleMedium?.copyWith(
                color: step.isCurrent ? calm.onHero : calm.textPrimary),
          ),
          AppGap.xs,
          Text(
            meta,
            style: textTheme.bodySmall?.copyWith(
                color:
                    step.isCurrent ? calm.onHeroMuted : calm.textSecondary),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Material(
        // Chỉ chặng đang học có nền; các chặng khác là chữ trên nền trang.
        color: step.isCurrent ? calm.hero : Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        child: InkWell(onTap: onOpen, child: content),
      ),
    );
  }
}
