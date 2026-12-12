import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Nhãn "AI soạn" trên mọi thẻ bài đọc.
///
/// Bài trong mục Tin tức do AI soạn để luyện đọc, kèm ảnh minh hoạ cũng do AI
/// tạo. Nhãn đứng ngay cạnh cấp độ để người học biết điều đó trước khi mở bài,
/// thay vì tưởng đây là tin báo thật.
class AiWrittenTag extends StatelessWidget {
  const AiWrittenTag({super.key});

  static const semanticLabel = 'Bài đọc do AI soạn';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: colors.border),
        ),
        child: Text(
          'AI soạn',
          style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
        ),
      ),
    );
  }
}
