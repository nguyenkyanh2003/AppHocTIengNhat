import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/course_checkpoint.dart';
import '../models/course_path.dart';
import '../models/lesson.dart';
import 'course_path_rows.dart';

/// Lộ trình một trình độ (bản thiết kế Japanese Cozy): một câu nói còn bao xa,
/// một dải mốc cả trình độ, rồi các chương bốn bài gập/mở được.
///
/// Chỉ chương đang học (và chương có chặng ôn đang chờ) mở sẵn: người học thấy
/// ngay việc tiếp theo, các chương khác thu lại thành một hàng chữ Hán — đã xong
/// thì là con dấu đất nung, chưa học thì là vòng nét đứt.
class CoursePathView extends StatefulWidget {
  const CoursePathView({
    super.key,
    required this.path,
    required this.onOpen,
    required this.onBrowseAll,
    this.onOpenCheckpoint,
    this.onOpenKana,
  });

  final CoursePath path;
  final ValueChanged<Lesson> onOpen;
  final VoidCallback onBrowseAll;

  /// Mở bảng chữ cái; chỉ hiện ở N5, trước chương đầu. `null` thì không hiện.
  final VoidCallback? onOpenKana;

  /// Mở một chặng ôn; `null` thì lộ trình không vẽ chặng ôn.
  final ValueChanged<CourseCheckpoint>? onOpenCheckpoint;

  @override
  State<CoursePathView> createState() => _CoursePathViewState();
}

/// Một chương: nhóm [checkpointEvery] bài liền nhau, kèm chặng ôn của nhóm.
class _Chapter {
  const _Chapter(this.number, this.steps, this.checkpoint);

  final int number;
  final List<CourseStep> steps;
  final CourseCheckpoint? checkpoint;

  bool get hasCurrent => steps.any((step) => step.isCurrent);
  int get doneCount => steps.where((step) => step.isDone).length;
}

class _CoursePathViewState extends State<CoursePathView> {
  late Set<int> _open = _defaultOpen();

  @override
  void didUpdateWidget(CoursePathView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path.level != widget.path.level) _open = _defaultOpen();
  }

  List<_Chapter> get _chapters {
    final checkpoints = widget.onOpenCheckpoint == null
        ? const <String, CourseCheckpoint>{}
        : {for (final checkpoint in widget.path.checkpoints) checkpoint.key: checkpoint};
    final steps = widget.path.steps;
    return [
      for (var start = 0; start < steps.length; start += checkpointEvery)
        () {
          final group = steps.skip(start).take(checkpointEvery).toList();
          return _Chapter(start ~/ checkpointEvery + 1, group, checkpoints[group.last.lesson.id]);
        }(),
    ];
  }

  Set<int> _defaultOpen() {
    final chapters = _chapters;
    final open = {
      for (final chapter in chapters)
        if (chapter.hasCurrent || (chapter.checkpoint?.isReady ?? false)) chapter.number,
    };
    // Đã xong cả trình độ: mở chương cuối để thấy chặng ôn cuối cùng.
    if (open.isEmpty && chapters.isNotEmpty) open.add(chapters.last.number);
    return open;
  }

  @override
  Widget build(BuildContext context) {
    final chapters = _chapters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PathHeader(path: widget.path, checkpoints: [for (final c in chapters) c.checkpoint]),
        const SizedBox(height: 18),
        if (widget.onOpenKana case final openKana? when widget.path.level == 'N5') ...[
          _KanaStartCard(onOpen: openKana),
          const SizedBox(height: 12),
        ],
        for (final chapter in chapters) ...[
          _ChapterCard(
            chapter: chapter,
            open: _open.contains(chapter.number),
            onToggle: () => setState(() {
              if (!_open.remove(chapter.number)) _open.add(chapter.number);
            }),
            onOpen: widget.onOpen,
            onOpenCheckpoint: widget.onOpenCheckpoint,
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: AppSpacing.xs),
        Center(child: CozyTextLink(label: 'Tìm bài theo chủ đề', onPressed: widget.onBrowseAll)),
      ],
    );
  }
}

/// "Còn 6 bài và 2 chặng ôn là xong N5", dải mốc và chỗ người học đang đứng.
class _PathHeader extends StatelessWidget {
  const _PathHeader({required this.path, required this.checkpoints});

  final CoursePath path;
  final List<CourseCheckpoint?> checkpoints;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lessonsLeft = path.total - path.doneCount;
    final reviewsLeft = checkpoints.where((c) => c != null && !c.isDone).length;
    final reviewsDone = checkpoints.where((c) => c?.isDone ?? false).length;
    final reviewsTotal = checkpoints.whereType<CourseCheckpoint>().length;
    final left = [
      if (lessonsLeft > 0) '$lessonsLeft bài',
      if (reviewsLeft > 0) '$reviewsLeft chặng ôn',
    ];
    final headline = left.isEmpty ? 'Đã học xong ${path.level}' : 'Còn ${left.join(' và ')}\nlà xong ${path.level}';
    final current = path.current?.lesson.order;
    final small = AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(headline,
              style: AppTypography.ui(
                  size: AppTypography.headline, weight: FontWeight.w800, color: colors.textPrimary, height: 1.25)),
        ),
        const SizedBox(height: 10),
        Semantics(
          label: 'Đã qua ${path.doneCount} trên ${path.total} bài'
              '${reviewsTotal == 0 ? '' : ' và $reviewsDone trên $reviewsTotal chặng ôn'}',
          child: ExcludeSemantics(child: _MilestoneStrip(path: path, checkpoints: checkpoints)),
        ),
        if (path.steps.isNotEmpty) ...[
          const SizedBox(height: 10),
          ExcludeSemantics(
            // Wrap, không Row: chữ phóng to thì ba nhãn xuống dòng thay vì tràn.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text('Bài ${path.steps.first.lesson.order}', style: small),
                if (current != null) Text('Bạn đang ở Bài $current', style: small),
                Text('Bài ${path.steps.last.lesson.order}', style: small),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Mỗi bài một vạch (bài đang học cao hơn, màu cát), mỗi chặng ôn một hình thoi.
class _MilestoneStrip extends StatelessWidget {
  const _MilestoneStrip({required this.path, required this.checkpoints});

  final CoursePath path;
  final List<CourseCheckpoint?> checkpoints;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final children = <Widget>[];
    for (final (index, step) in path.steps.indexed) {
      if (index > 0) children.add(const SizedBox(width: 4));
      children.add(Expanded(
        child: Container(
          height: step.isCurrent ? 12 : 8,
          decoration: BoxDecoration(
            color: step.isDone
                ? AppColors.progress
                : step.isCurrent
                    ? colors.sand
                    : colors.border,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ));
      final isChapterEnd = (index + 1) % checkpointEvery == 0 || index == path.steps.length - 1;
      final checkpoint = isChapterEnd ? checkpoints.elementAtOrNull(index ~/ checkpointEvery) : null;
      if (checkpoint != null) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 6, right: 2),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: checkpoint.isDone ? AppColors.progress : colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ));
      }
    }
    return SizedBox(height: 14, child: Row(children: children));
  }
}

/// Bước trước Bài 1 của N5: bảng chữ cái. Chưa đọc được あ thì chưa học được bài
/// nào, nên lộ trình chỉ rõ chỗ bắt đầu thật; ai thuộc rồi thì bỏ qua.
class _KanaStartCard extends StatelessWidget {
  const _KanaStartCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Trước Bài 1: Bảng chữ cái Hiragana và Katakana. Đã thuộc thì bỏ qua.',
      excludeSemantics: true,
      onTap: onOpen,
      child: Material(
        color: colors.surfaceVariant,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: colors.tint, borderRadius: AppRadius.mdAll),
                  child: Text('あ',
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.japaneseDisplay(size: 24, weight: FontWeight.w600, color: colors.primaryStrong)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Trước Bài 1',
                          style: AppTypography.ui(
                              size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                      const SizedBox(height: 2),
                      Text('Bảng chữ cái',
                          style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary)),
                      Text('Hiragana và Katakana. Đã thuộc thì bỏ qua.',
                          style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                LineIcon(CozyIcon.chevronRight, size: 20, strokeWidth: 2, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Một chương: đầu chương bấm được để gập/mở.
class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.open,
    required this.onToggle,
    required this.onOpen,
    required this.onOpenCheckpoint,
  });

  final _Chapter chapter;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<Lesson> onOpen;
  final ValueChanged<CourseCheckpoint>? onOpenCheckpoint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final steps = chapter.steps;
    final range = steps.length == 1
        ? 'Bài ${steps.first.lesson.order}'
        : 'Bài ${steps.first.lesson.order}–${steps.last.lesson.order}';
    final status = chapter.doneCount == steps.length
        ? 'Xong'
        : chapter.doneCount > 0 || chapter.hasCurrent
            ? '${chapter.doneCount}/${steps.length} bài'
            : 'Sắp tới';

    return Material(
      color: chapter.hasCurrent ? colors.surface : colors.surfaceVariant,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: 'Chương ${chapter.number}, $range, $status',
            excludeSemantics: true,
            onTap: onToggle,
            child: InkWell(
              onTap: onToggle,
              child: Container(
                constraints: const BoxConstraints(minHeight: 60),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(range,
                              style: AppTypography.ui(
                                  size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                          const SizedBox(height: 2),
                          Text('Chương ${chapter.number}',
                              style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      // Ghi chú ngắn nằm sát mép phải; chữ phóng to thì xuống dòng trong khung này.
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: Text(status,
                          textAlign: TextAlign.end,
                          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: MediaQuery.of(context).disableAnimations ? Duration.zero : AppDurations.normal,
                      child: LineIcon(CozyIcon.chevronRight, size: 20, strokeWidth: 2, color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final step in steps) ...[
                    if (step.isCurrent)
                      CurrentLessonCard(step: step, onOpen: () => onOpen(step.lesson))
                    else
                      PathLessonRow(step: step, onOpen: () => onOpen(step.lesson)),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (chapter.checkpoint case final checkpoint?)
                    CheckpointRow(
                      checkpoint: checkpoint,
                      number: chapter.number,
                      onOpen: () => onOpenCheckpoint!(checkpoint),
                    ),
                ],
              ),
            )
          else
            ExcludeSemantics(child: CollapsedChapterMarks(steps: steps, checkpoint: chapter.checkpoint)),
        ],
      ),
    );
  }
}
