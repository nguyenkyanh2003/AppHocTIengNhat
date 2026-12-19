import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../auth/providers/auth_provider.dart';

/// Lời mời tạo tài khoản cho người đang học thử. Đã đăng nhập thì không chiếm chỗ.
class KanaGuestInvite extends StatelessWidget {
  const KanaGuestInvite({super.key});

  /// Đang học thử, chưa đăng nhập. Màn thử không lắp `AuthProvider` thì không tính.
  static bool isGuest(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    return auth != null && !auth.isAuthenticated;
  }

  @override
  Widget build(BuildContext context) {
    if (!isGuest(context)) return const SizedBox.shrink();

    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: CozyPanel(
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bạn đang học thử',
                style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary)),
            const SizedBox(height: AppSpacing.xs),
            Text('Tạo tài khoản để học bài đầu tiên. Các chữ bạn đã thuộc được giữ lại.',
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.45)),
            const SizedBox(height: AppSpacing.md),
            CozyOutlineButton(
              label: 'Tạo tài khoản miễn phí',
              height: 48,
              onPressed: () => context.push('/register'),
            ),
          ],
        ),
      ),
    );
  }
}
