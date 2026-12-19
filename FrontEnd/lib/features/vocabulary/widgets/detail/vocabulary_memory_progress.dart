import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../models/vocabulary.dart';
import '../../../../shared/widgets/cozy_marks.dart';
import 'detail_section.dart';

/// Mức ghi nhớ của từ theo hộp SRS (Leitner 1–5): mỗi lần ôn đúng từ lên một
/// hộp và lần ôn sau cách xa hơn, ôn sai thì về hộp 1.
///
/// Có lịch ôn thì kèm ngày ôn tới và nút đặt lại lịch — đặt lại được cả khi
/// thẻ chưa đến hạn, điều màn ôn tập không làm được.
class VocabularyMemoryProgress extends StatelessWidget {
  const VocabularyMemoryProgress({
    super.key,
    required this.vocabulary,
    this.onResetSchedule,
    this.resetting = false,
    this.now,
  });

  final Vocabulary vocabulary;
  final VoidCallback? onResetSchedule;
  final bool resetting;

  /// Giờ hiện tại; test truyền vào để ngày đến hạn không phụ thuộc lúc chạy.
  final DateTime? now;

  static const int maxBox = 5;
  static const List<String> _labels = [
    'Mới nhớ',
    'Đang quen',
    'Khá nhớ',
    'Nhớ tốt',
    'Thuộc lòng',
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final learned = vocabulary.isLearned;
    final box = learned ? (vocabulary.reviewBox ?? 1).clamp(1, maxBox) : 0;

    return DetailSection(
      title: 'Mức ghi nhớ',
      icon: Icons.psychology_alt_outlined,
      trailing: learned
          ? Text('Hộp $box/$maxBox', style: textTheme.labelLarge)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentBar(total: maxBox, done: box, gap: AppSpacing.xs, semanticLabel: 'Hộp ghi nhớ $box trên $maxBox'),
          AppGap.md,
          Text(
            learned
                ? _labels[box - 1]
                : 'Chưa học — đánh dấu "Đã học" để từ này vào lịch ôn tập.',
            style: learned ? textTheme.titleSmall : textTheme.bodySmall,
          ),
          if (vocabulary.srsProgress case final progress?) ...[
            AppGap.xs,
            ..._nextReview(context, progress.nextReview),
            if (onResetSchedule != null)
              TextButton.icon(
                onPressed: resetting ? null : onResetSchedule,
                // Không lề trái: nút thẳng hàng với các dòng chữ phía trên.
                style: TextButton.styleFrom(padding: const EdgeInsets.only(right: AppSpacing.md)),
                icon: const Icon(Icons.restart_alt),
                label: const Text('Đặt lại lịch ôn'),
              ),
          ],
        ],
      ),
    );
  }

  /// Ngày đã qua thì nói là đã đến hạn và mở lối ôn, không ghi "Lần ôn tới" một ngày trong quá khứ.
  List<Widget> _nextReview(BuildContext context, DateTime nextReview) {
    final style = Theme.of(context).textTheme.bodySmall;
    final current = (now ?? DateTime.now()).toLocal();
    final local = nextReview.toLocal();
    if (local.isAfter(current)) return [Text('Lần ôn tới: ${_formatDate(nextReview)}', style: style)];

    final sameDay = local.year == current.year && local.month == current.month && local.day == current.day;
    String two(int n) => n.toString().padLeft(2, '0');
    return [
      Text(sameDay ? 'Đến hạn ôn hôm nay' : 'Quá hạn ôn từ ${two(local.day)}/${two(local.month)}',
          style: style?.copyWith(fontWeight: FontWeight.w700, color: context.colors.textPrimary)),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
        child: FilledButton.tonal(onPressed: () => context.push('/srs'), child: const Text('Ôn ngay')),
      ),
    ];
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
  }
}
