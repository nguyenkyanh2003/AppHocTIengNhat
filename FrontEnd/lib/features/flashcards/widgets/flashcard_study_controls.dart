import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';

/// Hai nút chấm thẻ dưới cùng màn học: "Chưa nhớ" (thẻ quay lại cuối phiên) và
/// "Đã nhớ" (thẻ xong). Phím ← / → làm cùng việc trên bàn phím.
class FlashcardAnswerBar extends StatelessWidget {
  const FlashcardAnswerBar({super.key, required this.onAgain, required this.onKnown});

  final VoidCallback onAgain;
  final VoidCallback onKnown;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.xl),
      child: Row(
        children: [
          Expanded(
            child: CozyOutlineButton(label: 'Chưa nhớ', leadingIcon: CozyIcon.undo, height: 54, onPressed: onAgain),
          ),
          AppGap.md,
          Expanded(
            child: CozyPrimaryButton(label: 'Đã nhớ', leadingIcon: CozyIcon.check, onPressed: onKnown),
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
    return Material(
      color: colors.surface,
      shape: CircleBorder(side: BorderSide(color: colors.border, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: CozyIconButton(
        icon: CozyIcon.speaker,
        tooltip: 'Nghe phát âm',
        iconSize: 22,
        color: colors.textPrimary,
        onPressed: () => pronounce(context, text: text, hint: 'Thẻ vẫn học được bằng mắt.'),
      ),
    );
  }
}
