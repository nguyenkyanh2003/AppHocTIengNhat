import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/level_badge.dart';
import '../models/hanviet.dart';
import '../providers/kanji_family_provider.dart';
import 'hanviet_text.dart';

/// "Đoán nghĩa qua Hán Việt" trên trang một chữ Kanji: các từ cùng gốc, mỗi từ kèm âm Hán
/// Việt với âm của chính chữ này được tô đậm, và các bẫy Hán Việt chứa chữ đó.
class KanjiFamilySection extends StatelessWidget {
  const KanjiFamilySection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final provider = context.watch<KanjiFamilyProvider>();
    final family = provider.state.valueOrNull;
    // Chữ không có từ nào cùng gốc: bỏ cả mục, không hiện một khung trống.
    if (family != null && family.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.xs),
            child: Text('Đoán nghĩa qua Hán Việt',
                style:
                    AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary)),
          ),
          AsyncView<KanjiFamily>(
            state: provider.state,
            compact: true,
            onRetry: provider.retry,
            builder: (context, family) => _FamilyBody(family: family),
          ),
        ],
      ),
    );
  }
}

class _FamilyBody extends StatefulWidget {
  const _FamilyBody({required this.family});

  final KanjiFamily family;

  @override
  State<_FamilyBody> createState() => _FamilyBodyState();
}

class _FamilyBodyState extends State<_FamilyBody> {
  static const _collapsed = 5;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final family = widget.family;
    final words = _expanded ? family.words : family.words.take(_collapsed).toList();
    final hidden = family.words.length - words.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (family.hanviet.isNotEmpty && family.words.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.md),
            child: Text(
              'Nhớ âm ${family.hanviet.toUpperCase()} là dễ đoán nghĩa những từ này:',
              style: AppTypography.ui(size: 14, color: colors.textSecondary, height: 1.4),
            ),
          ),
        if (words.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                for (final (index, word) in words.indexed)
                  _WordRow(
                    word: word,
                    character: family.character,
                    isLast: index == words.length - 1 && hidden == 0,
                  ),
                if (hidden > 0)
                  TextButton(
                    onPressed: () => setState(() => _expanded = true),
                    child: Text('Xem thêm $hidden từ'),
                  ),
              ],
            ),
          ),
        for (final trap in family.traps) ...[
          AppGap.md,
          HanvietTrapCard(trap: trap),
        ],
        AppGap.md,
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/hanviet'),
            icon: const Icon(Icons.psychology_alt_outlined),
            label: const Text('Luyện đoán nghĩa qua Hán Việt'),
          ),
        ),
      ],
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({required this.word, required this.character, required this.isLast});

  final HanvietWord word;
  final String character;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(word.word, style: AppTypography.japaneseDisplay(size: 19, color: colors.textPrimary)),
                    if (word.reading.isNotEmpty && word.reading != word.word)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(word.reading, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                      ),
                  ],
                ),
                HanvietText(word: word.word, hanviet: word.hanviet, focus: character),
                const SizedBox(height: 2),
                Text(word.meaning, style: AppTypography.ui(size: 14, color: colors.textPrimary, height: 1.4)),
              ],
            ),
          ),
          if (word.level case final level? when level.isNotEmpty) ...[
            AppGap.sm,
            LevelBadge(level, compact: true),
          ],
        ],
      ),
    );
  }
}

/// Một bẫy Hán Việt: nền hồng phấn, nói rõ nghĩa dễ đoán sai và nghĩa thật.
class HanvietTrapCard extends StatelessWidget {
  const HanvietTrapCard({super.key, required this.trap});

  final HanvietTrap trap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final body = AppTypography.ui(size: 14, color: calm.textPrimary, height: 1.45);

    return Container(
      padding: AppSpacing.page,
      decoration: BoxDecoration(color: calm.reminder, borderRadius: AppRadius.lgAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 18, color: calm.today),
              AppGap.xs,
              Expanded(
                child:
                    Text('Bẫy Hán Việt', style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: calm.today)),
              ),
            ],
          ),
          AppGap.sm,
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(trap.word, style: AppTypography.japaneseDisplay(size: 22, color: calm.textPrimary)),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(trap.reading, style: AppTypography.japaneseReading(color: calm.onReminderMuted)),
              ),
            ],
          ),
          Text(trap.hanviet,
              style:
                  AppTypography.ui(size: 13, weight: FontWeight.w700, color: calm.onReminderMuted, letterSpacing: 0.4)),
          AppGap.sm,
          Text.rich(
            TextSpan(style: body, children: [
              const TextSpan(text: 'Không phải “'),
              TextSpan(text: trap.literal, style: const TextStyle(decoration: TextDecoration.lineThrough)),
              const TextSpan(text: '” mà là '),
              TextSpan(text: trap.meaning, style: const TextStyle(fontWeight: FontWeight.w800)),
              const TextSpan(text: '.'),
            ]),
          ),
        ],
      ),
    );
  }
}
