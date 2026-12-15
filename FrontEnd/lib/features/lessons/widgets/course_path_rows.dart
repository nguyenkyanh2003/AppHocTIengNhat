import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/course_checkpoint.dart';
import '../models/course_path.dart';
import '../models/lesson_emblem.dart';
import '../models/lesson_study_step.dart';

/// Độ nghiêng của con dấu bài đã xong — lệch nhẹ mỗi bài một chút, như đóng tay.
const List<double> _stampAngles = [-6, 4, -3, 7];

/// Con dấu chữ Hán của một bài: đóng rồi thì đất nung nghiêng, chưa học thì
/// vòng nét đứt.
class LessonStamp extends StatelessWidget {
  const LessonStamp({super.key, required this.step, this.size = 40});

  final CourseStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = step.isDone;
    return HankoStamp(
      lessonEmblem(step.lesson),
      size: size,
      round: true,
      dashed: !done,
      angle: done ? _stampAngles[step.lesson.order % _stampAngles.length] : 0,
      color: done ? colors.clay : colors.faint,
      textColor: done ? colors.readable(colors.clay) : colors.textSecondary,
      fontSize: size * 0.48,
    );
  }
}

/// Bài đang học: thẻ viền xanh, chữ Hán trong vòng tròn đặc, nút "Học tiếp".
class CurrentLessonCard extends StatelessWidget {
  const CurrentLessonCard({super.key, required this.step, required this.onOpen});

  final CourseStep step;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lesson = step.lesson;
    final words = lesson.vocabularies.length;
    final meta = [
      '${estimateLessonMinutes(lesson)} phút',
      if (words > 0) '$words từ mới',
    ].join(' · ');

    return Semantics(
      button: true,
      label: 'Bài ${lesson.order}: ${lesson.displayTitle}, đang học',
      excludeSemantics: true,
      onTap: onOpen,
      child: CozyPanel(
        radius: 16,
        padding: const EdgeInsets.all(14),
        borderColor: colors.action,
        borderWidth: 2,
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: colors.action, shape: BoxShape.circle),
                  child: Text(lessonEmblem(lesson),
                      style: AppTypography.japaneseDisplay(size: 24, weight: FontWeight.w700, color: colors.onAction)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ĐANG HỌC · BÀI ${lesson.order}',
                          style: AppTypography.ui(
                              size: AppTypography.caption,
                              weight: FontWeight.w800,
                              color: colors.action,
                              letterSpacing: 0.3)),
                      Text(lesson.displayTitle,
                          style: AppTypography.ui(
                              size: AppTypography.subtitle,
                              weight: FontWeight.w800,
                              color: colors.textPrimary,
                              height: 1.33)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(meta,
                style: AppTypography.ui(
                    size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
            const SizedBox(height: AppSpacing.md),
            CozyPrimaryButton(label: 'Học tiếp', height: 48, fontSize: 16, onPressed: onOpen),
          ],
        ),
      ),
    );
  }
}

/// Một bài không phải bài đang học: con dấu, "Bài N", tên bài, ghi chú bên phải.
class PathLessonRow extends StatelessWidget {
  const PathLessonRow({super.key, required this.step, required this.onOpen});

  final CourseStep step;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lesson = step.lesson;
    final note = step.isDone ? 'Xong' : 'Sau Bài ${lesson.order - 1}';

    return Semantics(
      button: true,
      label: 'Bài ${lesson.order}: ${lesson.displayTitle}, ${step.isDone ? 'đã xong' : 'chưa học'}',
      excludeSemantics: true,
      onTap: onOpen,
      child: InkWell(
        onTap: onOpen,
        borderRadius: AppRadius.mdAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 6),
          child: Row(
            children: [
              LessonStamp(step: step),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bài ${lesson.order}',
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                    Text(lesson.displayTitle,
                        style:
                            AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.textPrimary)),
                  ],
                ),
              ),
              if (lesson.order > 1 || step.isDone) ...[
                const SizedBox(width: AppSpacing.sm),
                ConstrainedBox(
                  // Ghi chú ngắn nằm sát mép phải; chữ phóng to thì xuống dòng trong khung này.
                  constraints: const BoxConstraints(maxWidth: 112),
                  child: Text(note,
                      textAlign: TextAlign.end,
                      style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Chặng ôn cuối chương: lá cờ cát trong khung nét đứt.
class CheckpointRow extends StatelessWidget {
  const CheckpointRow({super.key, required this.checkpoint, required this.number, required this.onOpen});

  final CourseCheckpoint checkpoint;
  final int number;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (state, note) = switch (checkpoint.state) {
      CheckpointState.done => ('đã qua', 'Đã qua'),
      CheckpointState.ready => ('nên ôn bây giờ', 'Ôn ngay'),
      CheckpointState.upcoming => ('nên làm sau bài ${checkpoint.lastOrder}', 'Sau Bài ${checkpoint.lastOrder}'),
    };
    final ready = checkpoint.isReady;

    return Semantics(
      button: true,
      label: 'Chặng ôn ${checkpoint.rangeLabel}, $state',
      excludeSemantics: true,
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Material(
          color: colors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: DashedBox(
              radius: 14,
              color: ready ? colors.sand : colors.border,
              width: ready ? 2 : 1.2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: LineIcon(CozyIcon.flag,
                            size: 26, color: checkpoint.isDone ? AppColors.progress : colors.sand),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Chặng ôn $number',
                              style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary)),
                          Text(
                            '$checkpointQuestions câu · qua khi đúng từ ${checkpointRequired(checkpointQuestions)} câu',
                            style: AppTypography.ui(size: 13, color: colors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      // Ghi chú ngắn nằm sát mép phải; chữ phóng to thì xuống dòng trong khung này.
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: Text(note,
                          textAlign: TextAlign.end,
                          style: AppTypography.ui(
                              size: 13,
                              weight: ready ? FontWeight.w800 : FontWeight.w700,
                              color: ready ? colors.readable(colors.clay) : colors.textSecondary)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chương đang gập: một hàng con dấu và hình thoi chặng ôn.
class CollapsedChapterMarks extends StatelessWidget {
  const CollapsedChapterMarks({super.key, required this.steps, this.checkpoint});

  final List<CourseStep> steps;
  final CourseCheckpoint? checkpoint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final step in steps) LessonStamp(step: step, size: 38),
          if (checkpoint case final checkpoint?)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: checkpoint.isDone ? AppColors.progress : colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
