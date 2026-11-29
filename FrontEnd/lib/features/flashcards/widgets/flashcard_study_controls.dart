import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/pronounce.dart';

/// Hai nút chấm thẻ dưới cùng màn học: "Chưa nhớ" (thẻ quay lại cuối phiên) và
/// "Đã nhớ" (thẻ xong). Phím ← / → làm cùng việc trên bàn phím.
class FlashcardAnswerBar extends StatelessWidget {
  const FlashcardAnswerBar({super.key, required this.onAgain, required this.onKnown});

  final VoidCallback onAgain;
  final VoidCallback onKnown;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.xl),
      child: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: onAgain,
              style: FilledButton.styleFrom(
                backgroundColor: Color.alphaBlend(AppColors.streak.withValues(alpha: 0.22), colors.surface),
                foregroundColor: colors.textPrimary,
                minimumSize: const Size(0, 52),
                textStyle: style,
              ),
              child: const Text('Chưa nhớ'),
            ),
          ),
          AppGap.md,
          Expanded(
            child: FilledButton(
              onPressed: onKnown,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52), textStyle: style),
              child: const Text('Đã nhớ'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút tròn nghe phát âm của mặt trước. Chỉ hiện khi mặt trước có chữ Nhật,
/// vì giọng đọc của app là giọng tiếng Nhật.
class FlashcardSpeakButton extends StatelessWidget {
  const FlashcardSpeakButton({super.key, required this.text});

  final String text;

  static final _japanese = RegExp(r'[぀-ヿ一-鿿]');

  static bool canSpeak(String text) => _japanese.hasMatch(text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton.outlined(
      tooltip: 'Nghe phát âm',
      iconSize: 22,
      style: IconButton.styleFrom(
        backgroundColor: colors.surface,
        side: BorderSide(color: colors.border),
        minimumSize: const Size(52, 52),
      ),
      icon: Icon(Icons.volume_up_outlined, color: colors.textPrimary),
      onPressed: () => pronounce(context, text: text, hint: 'Thẻ vẫn học được bằng mắt.'),
    );
  }
}
