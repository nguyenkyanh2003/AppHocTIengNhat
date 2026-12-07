import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kana.dart';

/// Chạm một ô của bảng: chữ to, cách đọc, chữ cùng âm ở bảng kia, và ba việc
/// làm được với nó — nghe, tập viết, luyện cả hàng.
Future<void> showKanaDetail(
  BuildContext context, {
  required Kana kana,
  required KanaScript script,
  required bool learned,
  required VoidCallback onPracticeRow,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CalmColors.of(context).background,
      builder: (_) => KanaDetailSheet(kana: kana, script: script, learned: learned, onPracticeRow: onPracticeRow),
    );

class KanaDetailSheet extends StatelessWidget {
  const KanaDetailSheet({
    super.key,
    required this.kana,
    required this.script,
    required this.learned,
    required this.onPracticeRow,
  });

  final Kana kana;
  final KanaScript script;
  final bool learned;
  final VoidCallback onPracticeRow;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final character = kana.of(script);
    final other = script == KanaScript.hiragana ? KanaScript.katakana : KanaScript.hiragana;
    // Âm ghép là hai chữ: tập viết từng chữ ở ô của chúng.
    final writable = character.runes.length == 1;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: calm.card,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: calm.cardBorder),
                  ),
                  child: Text(character,
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.japaneseDisplay(size: 56, color: calm.textPrimary).copyWith(height: 1.1)),
                ),
                AppGap.lg,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kana.romaji, style: AppTypography.ui(size: 24, weight: FontWeight.w800, color: calm.textPrimary)),
                      AppGap.xs,
                      Text('${other.label}: ${kana.of(other)}',
                          style: AppTypography.ui(size: 14, color: calm.textSecondary)),
                      AppGap.xs,
                      Text(learned ? 'Đã thuộc' : 'Chưa thuộc',
                          style: AppTypography.ui(
                              size: 13, weight: FontWeight.w800, color: learned ? calm.green : calm.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            AppGap.xl,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: () => pronounce(context, text: character, hint: 'Cách đọc Latin ở trên vẫn đọc theo được.'),
                  style: FilledButton.styleFrom(backgroundColor: calm.green, foregroundColor: calm.onGreen),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Nghe'),
                ),
                if (writable)
                  OutlinedButton.icon(
                    onPressed: () {
                      // Lấy router trước khi đóng tấm này: sau `pop` context của nó đang rời cây.
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.push('/kana/${Uri.encodeComponent(character)}/write');
                    },
                    icon: const Icon(Icons.draw_outlined),
                    label: const Text('Tập viết'),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onPracticeRow();
                  },
                  icon: const Icon(Icons.quiz_outlined),
                  label: const Text('Luyện hàng này'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
