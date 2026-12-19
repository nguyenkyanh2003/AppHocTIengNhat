import 'package:flutter/material.dart';

import '../../../shared/widgets/cozy_controls.dart';
import '../models/srs_progress.dart';

/// Chọn loại thẻ cần ôn: tất cả, chỉ từ vựng, chỉ Kanji, hoặc chỉ câu sai. `null` là tất cả.
class SrsTypeFilter extends StatelessWidget {
  const SrsTypeFilter({super.key, required this.selected, required this.onChanged, this.enabled = true});

  final String? selected;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  static const _options = <(String?, String)>[
    (null, 'Tất cả'),
    (SrsProgress.itemTypeVocabulary, 'Từ vựng'),
    (SrsProgress.itemTypeKanji, 'Kanji'),
    (SrsProgress.itemTypeExerciseQuestion, 'Câu sai'),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        // Chữ phóng to thì hàng cuộn ngang thay vì tràn; đủ chỗ thì nằm giữa.
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: (constraints.maxWidth - 40).clamp(0, double.infinity)),
            child: Center(
              child: CozySegmentTabs<String?>(
          options: _options,
          selected: selected,
          semanticLabel: 'Loại thẻ',
          onChanged: enabled
              ? (type) {
                  if (type != selected) onChanged(type);
                }
              : null,
              ),
            ),
          ),
        ),
      );
}
