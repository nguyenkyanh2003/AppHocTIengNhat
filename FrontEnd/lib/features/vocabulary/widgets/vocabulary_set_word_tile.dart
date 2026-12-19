import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/vocabulary.dart';

/// Một từ trong bộ học: số thứ tự, mặt chữ, cách đọc, âm Hán-Việt, nghĩa và
/// nút đánh dấu đã học ngay trên thẻ.
///
/// Khác [VocabularyCard] của màn tra cứu: trong một bộ mọi từ cùng cấp nên bỏ
/// nhãn cấp độ, và cách đọc chỉ hiện khi khác mặt chữ — từ viết bằng kana
/// (たいへんですね) không cần lặp lại chính nó ở dòng dưới.
class VocabularySetWordTile extends StatelessWidget {
  const VocabularySetWordTile({
    super.key,
    required this.index,
    required this.vocabulary,
    required this.onTap,
    required this.onToggleLearned,
    required this.onAddToFlashcard,
    this.busy = false,
  });

  /// Số thứ tự trong bộ, đếm từ 1.
  final int index;
  final Vocabulary vocabulary;
  final VoidCallback onTap;
  final VoidCallback onToggleLearned;
  final VoidCallback onAddToFlashcard;

  /// Đang có thao tác đánh dấu chạy — khoá nút để không gửi chồng lệnh.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final learned = vocabulary.isLearned;
    final reading = vocabulary.hiragana;
    final hanviet = vocabulary.hanviet;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: onTap,
        radius: 18,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: SizedBox(
                width: 26,
                child: Text(
                  '$index',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textDisabled),
                ),
              ),
            ),
            AppGap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vocabulary.word,
                    style: AppTypography.japaneseDisplay(size: 26, weight: FontWeight.w600, color: colors.textPrimary),
                  ),
                  if (reading.isNotEmpty && reading != vocabulary.word)
                    Text(reading, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                  if (hanviet != null && hanviet.isNotEmpty) ...[
                    AppGap.xs,
                    HanVietTag(hanviet, size: 12, underline: 2, flush: true),
                  ],
                  AppGap.sm,
                  Text(
                    vocabulary.meaning,
                    style: AppTypography.ui(size: AppTypography.body, color: colors.textPrimary, height: 1.4),
                  ),
                ],
              ),
            ),
            // Mỗi nút có chữ ngay dưới icon: một ô tròn và một xấp thẻ không chữ thì
            // người học phải đoán nghĩa.
            Column(
              children: [
                _LearnedToggle(learned: learned, onPressed: busy ? null : onToggleLearned),
                _TileAction(
                  label: 'Thêm thẻ',
                  tooltip: 'Thêm vào bộ thẻ của tôi',
                  onPressed: onAddToFlashcard,
                  child: LineIcon(CozyIcon.cards, size: 22, strokeWidth: 1.8, color: colors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ô tròn đánh dấu đã học: rỗng viền mảnh, thuộc rồi thì tô sage kèm dấu tích.
/// Chữ "Đã học" dưới ô đọc như nhãn của một ô chọn: rỗng là chưa, tích là rồi.
class _LearnedToggle extends StatelessWidget {
  const _LearnedToggle({required this.learned, required this.onPressed});

  final bool learned;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _TileAction(
      label: 'Đã học',
      tooltip: learned ? 'Bỏ đánh dấu đã học' : 'Đánh dấu đã học',
      toggled: learned,
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: learned ? colors.action : Colors.transparent,
          border: Border.all(color: learned ? colors.action : colors.textDisabled, width: 1.8),
        ),
        child: learned ? Center(child: LineIcon(CozyIcon.check, size: 15, strokeWidth: 2.6, color: colors.onAction)) : null,
      ),
    );
  }
}

/// Nút nhỏ bên phải thẻ từ: icon trên, chữ ngắn dưới, vùng chạm ít nhất 44 × 44.
class _TileAction extends StatelessWidget {
  const _TileAction({
    required this.label,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.toggled,
  });

  final String label;
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  /// Khác `null` thì là nút bật/tắt (đánh dấu đã học).
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        toggled: toggled,
        enabled: onPressed != null,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadius.mdAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 60, maxWidth: 60, minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(dimension: 26, child: Center(child: child)),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      size: AppTypography.caption,
                      weight: FontWeight.w700,
                      color: onPressed == null ? colors.textDisabled : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
