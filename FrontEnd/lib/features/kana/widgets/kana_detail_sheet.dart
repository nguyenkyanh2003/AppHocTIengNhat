import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../../kanji/widgets/kanji_stroke_canvas.dart';
import '../models/kana.dart';
import '../models/kana_mnemonics.dart';

/// Chạm một ô của bảng: tấm giấy trượt lên với chữ to trong ô vở, cách đọc,
/// chữ cùng âm ở bảng kia, mẹo nhớ — và việc làm được với nó: nghe, tập viết,
/// luyện cả hàng.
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
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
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
    final colors = context.colors;
    final character = kana.of(script);
    final other = script == KanaScript.hiragana ? KanaScript.katakana : KanaScript.hiragana;
    // Âm ghép là hai chữ: tập viết từng chữ ở ô của chúng.
    final writable = character.runes.length == 1;
    final mnemonic = kanaMnemonic(character);

    void practiceRow() {
      Navigator.of(context).pop();
      onPracticeRow();
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: 'Chữ $character',
                  excludeSemantics: true,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border, width: 1.5),
                    ),
                    child: CustomPaint(
                      painter: KanjiGridPainter(color: colors.border),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(character,
                              textScaler: TextScaler.noScaling,
                              style: AppTypography.japaneseDisplay(size: 76, color: colors.textPrimary)
                                  .copyWith(height: 1)),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kana.romaji,
                          style: AppTypography.ui(
                              size: 32, weight: FontWeight.w900, color: colors.textPrimary, height: 1.1)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SoftPill(learned ? 'Đã thuộc' : 'Chưa thuộc', outlined: !learned),
                          Text('${other.label}: ${kana.of(other)}',
                              style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mnemonic ?? 'Chưa có mẹo cho chữ này. Nhìn kỹ hình chữ rồi tập viết vài lần là nhớ.',
                        semanticsLabel: mnemonic == null ? null : 'Mẹo nhớ: $mnemonic',
                        style: AppTypography.ui(
                            size: AppTypography.bodySmall,
                            color: mnemonic == null ? colors.textSecondary : colors.textPrimary,
                            height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                CozySquareButton(
                  icon: CozyIcon.speaker,
                  tooltip: 'Nghe',
                  size: 54,
                  color: colors.primary,
                  onPressed: () =>
                      pronounce(context, text: character, hint: 'Cách đọc Latin ở trên vẫn đọc theo được.'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: writable
                      ? CozyPrimaryButton(
                          label: 'Tập viết',
                          leadingIcon: CozyIcon.pencil,
                          height: 54,
                          onPressed: () {
                            // Lấy router trước khi đóng tấm này: sau `pop` context của nó đang rời cây.
                            final router = GoRouter.of(context);
                            Navigator.of(context).pop();
                            router.push('/kana/${Uri.encodeComponent(character)}/write');
                          },
                        )
                      : CozyPrimaryButton(label: 'Luyện hàng này', height: 54, onPressed: practiceRow),
                ),
              ],
            ),
            if (writable) ...[
              const SizedBox(height: 8),
              Center(child: CozyTextLink(label: 'Luyện hàng này', onPressed: practiceRow)),
            ],
          ],
        ),
      ),
    );
  }
}
