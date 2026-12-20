import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/flashcard_deck.dart';

/// "Bộ thẻ của tôi › Bài 28 ›": đang ở đâu trong cây, chạm để quay ra ngoài.
class FlashcardDeckPath extends StatelessWidget {
  const FlashcardDeckPath({super.key, required this.path});

  final List<FlashcardDeckRef> path;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget step(String label, String location) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: CozyTextLink(
                label: label,
                color: colors.textSecondary,
                // `go` chứ không `push`: quay ra ngoài không chồng thêm trang.
                onPressed: () => context.go(location),
              ),
            ),
            ExcludeSemantics(child: LineIcon(CozyIcon.chevronRight, size: 14, color: colors.textSecondary)),
          ],
        );

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        step('Bộ thẻ của tôi', '/flashcards'),
        for (final deck in path) step(deck.title, '/flashcards/${deck.id}'),
      ],
    );
  }
}
