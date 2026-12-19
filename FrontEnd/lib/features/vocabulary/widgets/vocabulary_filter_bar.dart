import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/search_field.dart';

/// Ô tìm kiếm và bộ lọc cấp độ của màn từ vựng.
class VocabularyFilterBar extends StatelessWidget {
  const VocabularyFilterBar({
    super.key,
    required this.selectedLevel,
    required this.onSearch,
    required this.onLevelChanged,
  });

  final String? selectedLevel;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onLevelChanged;

  static const levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: SearchField(hint: 'Tìm từ vựng, hiragana hoặc nghĩa...', onSearch: onSearch),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: levels.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final level = levels[index];
              final selected = selectedLevel == level;

              return FilterChip(
                label: Text(level),
                selected: selected,
                onSelected: (value) =>
                    onLevelChanged(value ? level : null),
              );
            },
          ),
        ),
      ],
    );
  }
}
