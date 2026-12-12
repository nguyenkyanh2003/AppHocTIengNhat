import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/lesson_level.dart';

/// Hàng chọn trình độ của màn Bài học: Mọi trình độ · N5 · N4 · N3.
///
/// Luôn hiện và chỉ chọn một, để đổi trình độ mất đúng một chạm. Chip của trình
/// độ trong hồ sơ ghi thêm "trình độ của bạn" bằng chữ (một hình người không ai
/// đoán ra nghĩa), để người học vẫn biết đâu là cấp của mình khi đang xem cấp khác.
class LessonLevelBar extends StatelessWidget {
  const LessonLevelBar({
    super.key,
    required this.selectedLevel,
    required this.userLevel,
    required this.onChanged,
    this.includeAllLevels = true,
  });

  /// Cấp đang lọc; `null` là mọi trình độ.
  final String? selectedLevel;

  /// Trình độ trong hồ sơ đã chuẩn hoá; `null` khi hồ sơ chưa có.
  final String? userLevel;

  final ValueChanged<String?> onChanged;

  /// Có nút "Mọi trình độ" hay không. Màn lộ trình tắt nó: một lộ trình luôn
  /// thuộc về một trình độ, gộp hết các cấp vào một con đường thì vô nghĩa.
  final bool includeAllLevels;

  static const allLevelsLabel = 'Mọi trình độ';

  /// Ghi sau tên cấp của chip trình độ trong hồ sơ: "N5 · trình độ của bạn".
  static const userLevelNote = ' · trình độ của bạn';

  @override
  Widget build(BuildContext context) {
    final options = <String?>[if (includeAllLevels) null, ...kLessonLevels];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.pageHorizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => AppGap.sm,
        itemBuilder: (context, index) {
          final level = options[index];
          final isUserLevel = level != null && level == userLevel;

          return ChoiceChip(
            label: isUserLevel
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Text(level), const Text(userLevelNote)],
                  )
                : Text(level ?? allLevelsLabel),
            selected: level == selectedLevel,
            showCheckmark: false,
            // Bấm lại cấp đang chọn không làm gì: nạp lại y hệt chỉ làm màn nháy.
            onSelected: (_) {
              if (level != selectedLevel) onChanged(level);
            },
          );
        },
      ),
    );
  }
}
