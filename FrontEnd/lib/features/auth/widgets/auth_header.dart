import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Đầu màn đăng nhập và đăng ký: mèo Yuzu trong một ô giấy, rồi lời chào.
///
/// Đây là màn đầu tiên người học thấy, nên nó phải nói ngay app này là app nào.
/// Trước đây chỗ này là một logo tròn 180px toạ trên một quầng bóng xanh và
/// biểu tượng dự phòng `Icons.translate` — đúng kiểu màn đăng nhập của bất kỳ
/// app nào. Yuzu và nền giấy kem là thứ Trang chủ đã dùng, nên người học gặp
/// lại đúng app ở màn thứ hai.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  static const double _mascot = 112;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: calm.hero,
            borderRadius: AppRadius.xlAll,
          ),
          child: const YuzuMascot(
              size: _mascot, semanticLabel: 'Mèo Yuzu đang vẫy chào'),
        ),
        AppGap.xl,
        Text(title, style: textTheme.headlineMedium, textAlign: TextAlign.center),
        AppGap.sm,
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(color: calm.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
