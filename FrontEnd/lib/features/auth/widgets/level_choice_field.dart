import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../lessons/models/lesson_level.dart';

/// Chọn trình độ JLPT khi đăng ký.
///
/// API đăng ký đã nhận `level` từ trước, nhưng màn đăng ký không hỏi, nên mọi
/// người học mới đều vào app với trình độ trống: Trang chủ và màn Bài học phải
/// đoán, và cùng đoán ra N5. Hỏi một câu ở đây là đủ để người học N3 không phải
/// lội qua bài N5 trước khi tự tìm ra chỗ sửa trong hồ sơ.
///
/// Có sẵn N5 nên không ai bị chặn: đây là một câu hỏi có đáp án mặc định, không
/// phải một bước bắt buộc.
class LevelChoiceField extends StatelessWidget {
  const LevelChoiceField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Trình độ hiện tại', style: textTheme.titleSmall),
        AppGap.xs,
        Text(
          'Để app mở đúng bài và đúng từ cho bạn. N5 là mức bắt đầu, N1 là cao '
          'nhất; đổi được bất cứ lúc nào trong hồ sơ.',
          style: textTheme.bodySmall,
        ),
        AppGap.sm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final level in kJlptLevels)
              ChoiceChip(
                label: Text(level),
                selected: level == value,
                showCheckmark: false,
                onSelected: (_) {
                  if (level != value) onChanged(level);
                },
              ),
          ],
        ),
      ],
    );
  }
}
