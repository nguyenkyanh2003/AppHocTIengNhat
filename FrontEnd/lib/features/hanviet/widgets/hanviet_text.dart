import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Chữ Hán (CJK) và dấu lặp 々 — mỗi chữ như vậy có đúng một âm Hán Việt.
final _kanji = RegExp('[一-鿿々]');

/// Âm Hán Việt của một từ, tô đậm âm của chữ [focus]: 政治 → **CHÍNH** TRỊ.
///
/// Âm được ghép theo thứ tự chữ Hán trong từ, nên chỉ tô khi số âm khớp số
/// chữ; không khớp (từ có nhiều cách đọc như "CƯỜNG, CƯỠNG") thì hiện nguyên.
class HanvietText extends StatelessWidget {
  const HanvietText({super.key, required this.word, required this.hanviet, this.focus});

  final String word;
  final String hanviet;
  final String? focus;

  /// Vị trí âm cần tô trong [hanviet]; `null` khi không xác định được.
  static int? focusIndex(String word, String hanviet, String? focus) {
    if (focus == null || focus.isEmpty) return null;
    final characters = [for (final char in word.split('')) if (_kanji.hasMatch(char)) char];
    final syllables = hanviet.trim().split(RegExp(r'\s+'));
    if (characters.length != syllables.length) return null;
    final index = characters.indexOf(focus);
    return index < 0 ? null : index;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppTypography.ui(size: 13, weight: FontWeight.w600, color: colors.textSecondary, letterSpacing: 0.4);
    final index = focusIndex(word, hanviet, focus);
    if (index == null) return Text(hanviet, style: style);

    final syllables = hanviet.trim().split(RegExp(r'\s+'));
    return Text.rich(
      TextSpan(style: style, children: [
        for (final (i, syllable) in syllables.indexed) ...[
          if (i > 0) const TextSpan(text: ' '),
          TextSpan(
            text: syllable,
            style: i == index ? TextStyle(fontWeight: FontWeight.w900, color: colors.primary) : null,
          ),
        ],
      ]),
    );
  }
}
