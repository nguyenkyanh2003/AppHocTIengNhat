import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_controls.dart';
import '../../../../shared/widgets/cozy_marks.dart';
import '../../../../shared/widgets/level_badge.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../models/vocabulary.dart';
import 'detail_section.dart';

/// Thẻ từ chính: cấp độ, mặt chữ lớn, cách đọc, âm Hán-Việt, nút phát âm,
/// nghĩa và nút "Đã học".
class VocabularyWordHero extends StatelessWidget {
  const VocabularyWordHero({
    super.key,
    required this.vocabulary,
    required this.onSpeak,
    required this.onToggleLearned,
    this.togglingLearned = false,
  });

  final Vocabulary vocabulary;
  final VoidCallback onSpeak;
  final VoidCallback onToggleLearned;
  final bool togglingLearned;

  @override
  Widget build(BuildContext context) {
    final reading = vocabulary.hiragana;
    final hanviet = vocabulary.hanviet;

    return DetailSection(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Row(
            children: [
              if (vocabulary.level != null) LevelBadge(vocabulary.level!),
              const Spacer(),
              if (vocabulary.usageContext != null)
                Flexible(
                  child: Text(
                    vocabulary.usageContext!,
                    style: AppTypography.ui(
                  size: AppTypography.caption, weight: FontWeight.w700, color: context.colors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          AppGap.xl,
          Text(
            vocabulary.word,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseDisplay(
              size: AppTypography.wordHero,
              color: context.colors.textPrimary,
            ),
          ),
          if (reading.isNotEmpty && reading != vocabulary.word)
            Text(
              reading,
              textAlign: TextAlign.center,
              style: AppTypography.japaneseReading(
                      color: context.colors.textSecondary)
                  .copyWith(
                fontSize: AppTypography.subtitle,
              ),
            ),
          if (hanviet != null && hanviet.isNotEmpty) ...[
            AppGap.sm,
            HanVietTag(hanviet.toUpperCase(), size: 15),
          ],
          AppGap.lg,
          _SpeakButton(onPressed: onSpeak),
          AppGap.xl,
          const DashedRule(),
          AppGap.xl,
          Text(
            vocabulary.meaning,
            textAlign: TextAlign.center,
            style: AppTypography.heroDisplay(size: AppTypography.title, color: context.colors.textPrimary),
          ),
          AppGap.xl,
          _LearnedButton(
            learned: vocabulary.isLearned,
            busy: togglingLearned,
            onPressed: onToggleLearned,
          ),
        ],
      ),
    );
  }
}

/// Nút loa tròn lớn — việc đầu tiên người học cần là nghe từ này đọc thế nào.
class _SpeakButton extends StatelessWidget {
  const _SpeakButton({required this.onPressed});

  final VoidCallback onPressed;

  /// `IconButton` gắn tooltip vào chính nút. Bọc `Tooltip` bên ngoài một nút
  /// thì nhãn dồn lên khối chữ bao ngoài và trình đọc màn hình gặp nút không tên.
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      tooltip: 'Nghe phát âm',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(60),
        backgroundColor: colors.tint,
        foregroundColor: colors.primaryStrong,
        side: BorderSide(color: colors.primary.withValues(alpha: 0.35), width: 1.5),
      ),
      icon: const LineIcon(CozyIcon.speakerLoud, size: 28, strokeWidth: 2),
    );
  }
}

/// Chưa học: nút chính "Đánh dấu đã học". Đã học: một dòng trạng thái kèm lối
/// bỏ đánh dấu nhỏ. Trạng thái mà vẽ thành nút đặc thì trông như việc cần bấm,
/// và bấm vào lại là bỏ từ khỏi lịch ôn.
class _LearnedButton extends StatelessWidget {
  const _LearnedButton({
    required this.learned,
    required this.busy,
    required this.onPressed,
  });

  final bool learned;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final onTap = busy ? null : onPressed;
    if (!learned) {
      return SizedBox(
        width: double.infinity,
        child: CozyPrimaryButton(
          label: 'Đánh dấu đã học',
          leadingIcon: CozyIcon.check,
          height: 50,
          fontSize: AppTypography.body,
          busy: busy,
          onPressed: onTap,
        ),
      );
    }
    final colors = context.colors;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: BoxDecoration(color: colors.tint, borderRadius: AppRadius.mdAll),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LineIcon(CozyIcon.check, size: 18, strokeWidth: 2, color: colors.primaryStrong),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text('Đã học · đang trong lịch ôn tập',
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.primaryStrong)),
              ),
            ],
          ),
        ),
        CozyTextLink(label: 'Bỏ đánh dấu đã học', onPressed: onTap),
      ],
    );
  }
}
