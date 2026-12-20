import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/flashcard_provider.dart';
import '../models/flashcard_deck.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import 'flashcard_deck_card.dart';
import 'flashcard_deck_path.dart';

/// Tên, mô tả và số liệu của bộ thẻ.
class FlashcardDeckHeader extends StatelessWidget {
  const FlashcardDeckHeader({
    super.key,
    required this.deck,
  });

  final FlashcardDeck deck;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final description = deck.description;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      child: CozyPanel(
        radius: 22,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (deck.path.isEmpty) ...[
              const SectionLabel('Bộ thẻ của tôi'),
              AppGap.xs,
            ] else
              FlashcardDeckPath(path: deck.path),
            Text(
              deck.title,
              style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary),
            ),
            if (description != null && description.isNotEmpty) ...[
              AppGap.xs,
              Text(
                description,
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5),
              ),
            ],
            AppGap.md,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                SoftPill('${deck.treeCardCount} thẻ'),
                if (deck.deckCount > 0) SoftPill('${deck.deckCount} bộ con'),
                SoftPill('${deck.studyCount} lượt học', outlined: true),
                if (deck.level != null) LevelBadge(deck.level!),
              ],
            ),
            if (deck.treeCardCount > 0) ...[
              AppGap.lg,
              SizedBox(
                width: double.infinity,
                child: CozyPrimaryButton(
                  label: deck.deckCount > 0 ? 'Học cả bộ' : 'Bắt đầu học',
                  busy: context.select<FlashcardProvider, bool>((provider) => provider.openingStudyId == deck.id),
                  trailingIcon: CozyIcon.arrowRight,
                  height: 50,
                  onPressed: () => startDeckStudy(context, deck),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
