import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/state/provider_reset_service.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/google_sign_in_reply.dart';
import '../providers/auth_provider.dart';
import 'form_error_box.dart';
import 'google_link_dialog.dart';
import 'google_sign_in_button.dart';

/// Lối vào bằng Google trong thẻ đăng nhập và đăng ký, kèm vạch "hoặc".
///
/// Người đã từng vào thì bấm một nút là xong (router tự chuyển trang). Người mới được
/// đưa sang chọn trình độ; email trùng tài khoản cũ thì hỏi mật khẩu cũ một lần.
/// Bản build không có mã Google thì không hiện gì.
class GoogleSignInSection extends StatefulWidget {
  const GoogleSignInSection({super.key, required this.dividerLabel, this.dividerBelow = false});

  final String dividerLabel;

  /// Vạch nằm dưới nút (nút đứng đầu biểu mẫu) thay vì nằm trên.
  final bool dividerBelow;

  @override
  State<GoogleSignInSection> createState() => _GoogleSignInSectionState();
}

class _GoogleSignInSectionState extends State<GoogleSignInSection> {
  bool _busy = false;
  String? _error;

  Future<void> _onToken(String token) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Như đăng nhập bằng mật khẩu: dữ liệu của người dùng trước không được còn lại.
    ProviderResetService.resetAllProviders(context);
    final result = await context.read<AuthProvider>().signInWithGoogle(token);
    if (!mounted) return;

    switch (result.valueOrNull) {
      case GoogleSignupRequired():
        // Không chờ trang đó đóng: router tính lại khi AuthProvider đổi, và lời hứa của
        // `push` cũ không bao giờ xong — nút sẽ kẹt ở trạng thái đang chờ.
        unawaited(context.push('/register/google'));
      case GoogleLinkRequired(:final email):
        await showGoogleLinkDialog(context, idToken: token, email: email);
      case GoogleSignedIn() || null:
        break;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = result.errorOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!context.read<AuthProvider>().googleEnabled) return const SizedBox.shrink();
    final divider = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: _OrDivider(label: widget.dividerLabel),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.dividerBelow) divider,
        GoogleSignInButton(onToken: _onToken, busy: _busy),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: FormErrorBox(message: error),
          ),
        if (widget.dividerBelow) divider,
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = Expanded(child: Divider(height: 1, color: colors.border));
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(label, style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        ),
        line,
      ],
    );
  }
}
