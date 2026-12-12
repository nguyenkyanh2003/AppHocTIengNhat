import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/vocabulary.dart';

/// Một dòng từ vựng trong danh sách: chữ Nhật lớn bên trái, cách đọc và nghĩa
/// bên dưới, nút nghe và thêm thẻ bên phải — như một dòng trong sổ từ.
class VocabularyCard extends StatelessWidget {
  const VocabularyCard({
    super.key,
    required this.vocabulary,
    this.onTap,
    this.onAddToFlashcard,
    this.onPlayAudio,
  });

  final Vocabulary vocabulary;
  final VoidCallback? onTap;
  final VoidCallback? onAddToFlashcard;
  final VoidCallback? onPlayAudio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: onTap,
        radius: 18,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        vocabulary.word,
                        style: AppTypography.japaneseDisplay(
                            size: 22, weight: FontWeight.w600, color: colors.textPrimary),
                      ),
                      if (vocabulary.level != null) LevelBadge(vocabulary.level!, compact: true),
                      if (vocabulary.isLearned)
                        Semantics(
                          label: 'Đã học',
                          child: LineIcon(CozyIcon.check, size: 16, strokeWidth: 2.4, color: colors.ok),
                        ),
                    ],
                  ),
                  if (vocabulary.hiragana.isNotEmpty && vocabulary.hiragana != vocabulary.word)
                    Text(vocabulary.hiragana, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    vocabulary.meaning,
                    style: AppTypography.ui(size: AppTypography.bodySmall + 1, color: colors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Không đợi có file âm thanh: thiếu file thì `pronounce` đọc bằng giọng máy.
            if (onPlayAudio != null)
              CozyIconButton(
                icon: CozyIcon.speaker,
                tooltip: 'Phát âm',
                color: colors.primary,
                iconSize: 22,
                onPressed: onPlayAudio,
              ),
            if (onAddToFlashcard != null)
              CozyIconButton(
                icon: CozyIcon.cards,
                tooltip: 'Thêm vào bộ thẻ của tôi',
                color: colors.textSecondary,
                iconSize: 22,
                strokeWidth: 1.8,
                onPressed: onAddToFlashcard,
              ),
          ],
        ),
      ),
    );
  }
}
