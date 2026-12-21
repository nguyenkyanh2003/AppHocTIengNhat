import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';

/// Màn trước câu đầu của Đoán nghĩa qua Hán Việt: chọn cấp ở dải phía trên rồi mới vào
/// lượt, để cấp không bị đổi giữa chừng.
class HanvietQuizIntro extends StatelessWidget {
  const HanvietQuizIntro({super.key, required this.level, required this.count, required this.onBegin});

  final String level;

  /// Số câu của lượt vừa tải.
  final int count;
  final VoidCallback onBegin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('$count câu ở trình độ $level',
            style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: colors.textPrimary)),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Mỗi câu cho một từ kèm âm Hán Việt, bạn dựa vào đó để chọn nghĩa đúng. Ví dụ 注意 là CHÚ Ý.\n\n'
          'Khoảng một phần tư số câu là bẫy: 勉強 là MIỄN CƯỠNG, nhưng trong tiếng Nhật lại có nghĩa là học.',
          style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: AppSpacing.xl),
        CozyPrimaryButton(label: 'Bắt đầu', onPressed: onBegin),
      ],
    );
  }
}
