import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../../lessons/models/lesson.dart';
import '../../lessons/models/lesson_emblem.dart';

/// Ba tình huống của Trang chủ.
enum TonightMode {
  /// Có việc: ôn thẻ đến hạn và/hoặc học tiếp bài.
  plan,

  /// Người mới hoàn toàn: bắt đầu bằng 5 chữ Hiragana đầu tiên.
  newcomer,

  /// Đủ mục tiêu, không còn thẻ đến hạn.
  done,
}

/// Thẻ "việc tối nay" — câu trả lời cho "giờ học gì", với đúng một nút chính.
///
/// Ôn trước, học sau (như WaniKani, Anki): thẻ đến hạn là việc không chờ được,
/// nên khi có thẻ thì nút chính dẫn vào phiên ôn, còn bài mới là liên kết phụ.
class TonightPlanCard extends StatelessWidget {
  const TonightPlanCard({
    super.key,
    required this.mode,
    required this.period,
    required this.dueCount,
    required this.lesson,
  });

  final TonightMode mode;

  /// "Tối nay", "Sáng nay"…
  final String period;
  final int dueCount;

  /// Bài nên học tiếp; `null` khi đã học hết hoặc chưa tải xong.
  final Lesson? lesson;

  @override
  Widget build(BuildContext context) => CozyPanel(
        radius: 24,
        padding: EdgeInsets.fromLTRB(20, mode == TonightMode.done ? 8 : 20, 20, 20),
        child: switch (mode) {
          TonightMode.plan => _Plan(period: period, dueCount: dueCount, lesson: lesson),
          TonightMode.newcomer => _Newcomer(lesson: lesson),
          TonightMode.done => _Done(period: period, lesson: lesson),
        },
      );
}

void _openLesson(BuildContext context, Lesson? lesson) =>
    context.push(lesson == null ? '/roadmap' : '/lessons/${lesson.id}');

class _Plan extends StatelessWidget {
  const _Plan({required this.period, required this.dueCount, required this.lesson});

  final String period;
  final int dueCount;
  final Lesson? lesson;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasDue = dueCount > 0;
    final reviewMinutes = (dueCount / 3).ceil().clamp(1, 30);
    final minutes = (hasDue ? reviewMinutes : 0) + (lesson == null ? 0 : 10);
    final title = switch ((hasDue, lesson)) {
      (true, null) => '$period: ôn $dueCount thẻ',
      (true, _) => '$period: ôn trước, học sau',
      (false, null) => '$period: chọn bài trong lộ trình',
      (false, _) => '$period: học tiếp',
    };
    final lessonTitle = lesson == null ? null : 'Bài ${lesson!.order} · ${lesson!.displayTitle}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(title,
                  style: AppTypography.ui(
                      size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary, height: 1.3)),
            ),
            if (minutes > 0)
              Text('~$minutes phút',
                  style: AppTypography.ui(size: 13, weight: FontWeight.w600, color: colors.textSecondary)),
          ],
        ),
        const SizedBox(height: 14),
        if (hasDue)
          _PlanStep(
            number: 1,
            filled: true,
            title: 'Ôn $dueCount thẻ đến hạn',
            subtitle: 'Từ vựng và Kanji · khoảng $reviewMinutes phút',
            art: const _CardStack(),
          ),
        if (hasDue && lesson != null)
          Padding(
            padding: const EdgeInsets.only(left: 13, top: 4, bottom: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _DottedConnector(color: colors.border),
            ),
          ),
        if (lesson != null)
          _PlanStep(
            number: hasDue ? 2 : 1,
            filled: !hasDue,
            title: lessonTitle!,
            subtitle: 'Từ mới, ngữ pháp, hội thoại · ~10 phút',
            art: _EmblemTile(char: lessonEmblem(lesson!)),
          ),
        const SizedBox(height: 18),
        if (hasDue)
          CozyPrimaryButton(
            label: 'Bắt đầu ôn $dueCount thẻ',
            trailingIcon: CozyIcon.arrowRight,
            onPressed: () => context.push('/srs'),
          )
        else
          CozyPrimaryButton(
            label: lesson == null ? 'Mở lộ trình' : 'Học tiếp Bài ${lesson!.order}',
            trailingIcon: CozyIcon.arrowRight,
            onPressed: () => _openLesson(context, lesson),
          ),
        if (hasDue && lesson != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: CozyTextLink(
              label: 'Bỏ qua ôn, vào thẳng Bài ${lesson!.order}',
              onPressed: () => _openLesson(context, lesson),
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanStep extends StatelessWidget {
  const _PlanStep({
    required this.number,
    required this.filled,
    required this.title,
    required this.subtitle,
    required this.art,
  });

  final int number;

  /// Bước của nút chính: số trên nền đặc. Bước sau: số trong vòng viền.
  final bool filled;
  final String title;
  final String subtitle;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? colors.action : null,
            border: filled ? null : Border.all(color: AppColors.progress, width: 2),
          ),
          child: Text('$number',
              style: AppTypography.ui(
                  size: AppTypography.bodySmall,
                  weight: FontWeight.w800,
                  color: filled ? colors.onAction : colors.textPrimary)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary, height: 1.3)),
              Text(subtitle,
                  style: AppTypography.ui(size: 13, color: colors.textSecondary, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        ExcludeSemantics(child: art),
      ],
    );
  }
}

/// Ba thẻ giấy chồng lệch — hình của "thẻ ôn".
class _CardStack extends StatelessWidget {
  const _CardStack();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget card(double left, double top, double angle, {Color? fill, String? char}) => Positioned(
          left: left,
          top: top,
          child: Transform.rotate(
            angle: angle * 3.1415926535 / 180,
            child: Container(
              width: 44,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill ?? colors.surfaceVariant,
                borderRadius: AppRadius.smAll,
                border: Border.all(color: colors.border),
              ),
              child: char == null
                  ? null
                  : Text(char,
                      style: AppTypography.japaneseDisplay(size: 24, weight: FontWeight.w700, color: colors.textPrimary)
                          .copyWith(height: 1.1)),
            ),
          ),
        );
    return SizedBox(
      width: 58,
      height: 52,
      child: Stack(children: [
        card(10, 2, 8),
        card(6, 4, 3),
        card(2, 5, -3, fill: colors.surface, char: '友'),
      ]),
    );
  }
}

class _EmblemTile extends StatelessWidget {
  const _EmblemTile({required this.char});

  final String char;

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.colors.tint, borderRadius: AppRadius.mdAll),
        child: Text(char,
            style: AppTypography.japaneseDisplay(size: 30, weight: FontWeight.w700, color: context.colors.textPrimary)
                .copyWith(height: 1.1)),
      );
}

class _DottedConnector extends StatelessWidget {
  const _DottedConnector({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 2,
              height: 2,
              margin: const EdgeInsets.symmetric(vertical: 1),
              color: color,
            ),
        ],
      );
}

class _Newcomer extends StatelessWidget {
  const _Newcomer({required this.lesson});

  final Lesson? lesson;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bước đầu tiên của bạn',
            style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary)),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 84,
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: colors.tint, borderRadius: BorderRadius.circular(18)),
                child: Text('あ',
                    style: AppTypography.japaneseDisplay(size: 52, color: colors.textPrimary).copyWith(height: 1.1)),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('5 chữ Hiragana đầu tiên',
                      style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary)),
                  const SizedBox(height: AppSpacing.xs),
                  Text('あ い う え お — mỗi chữ kèm một mẹo nhớ hình. Khoảng 6 phút.',
                      style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        CozyPrimaryButton(label: 'Học 5 chữ đầu tiên', onPressed: () => context.push('/kana')),
        const SizedBox(height: AppSpacing.xs),
        Center(
          child: CozyTextLink(
            label: lesson == null ? 'Mình biết bảng chữ rồi, xem lộ trình' : 'Mình biết bảng chữ rồi, vào Bài ${lesson!.order}',
            onPressed: () => _openLesson(context, lesson),
          ),
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.period, required this.lesson});

  final String period;
  final Lesson? lesson;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: YuzuMascot(pose: YuzuPose.sleep, size: 150, semanticLabel: 'Mèo Yuzu cuộn tròn ngủ')),
        Text('Xong việc ${period.toLowerCase()} rồi.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: 22, weight: FontWeight.w800, color: colors.textPrimary)),
        const SizedBox(height: 6),
        Text('Đủ mục tiêu XP, không còn thẻ đến hạn. Thẻ ôn kế tiếp sẽ tới vào ngày mai.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5)),
        const SizedBox(height: AppSpacing.lg),
        CozyOutlineButton(
          label: lesson == null ? 'Xem lại lộ trình' : 'Còn sức thì học thêm Bài ${lesson!.order}',
          height: 50,
          onPressed: () => _openLesson(context, lesson),
        ),
      ],
    );
  }
}
