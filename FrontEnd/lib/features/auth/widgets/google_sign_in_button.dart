import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/platform/in_app_browser.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../providers/auth_provider.dart';
import 'google_web_button.dart';

/// Nút "Tiếp tục với Google": chọn xong tài khoản thì gọi [onToken] với ID token.
///
/// Trên web nút là khung của Google nằm đè lên giao diện, bấm vào vùng đó không tới
/// được hộp thoại mở bên trên. Vì thế lúc [busy] (đang gửi, đang hỏi thêm) nút được gỡ ra.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.onToken, this.busy = false});

  final ValueChanged<String> onToken;
  final bool busy;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  StreamSubscription<String>? _tokens;
  bool _ready = false;
  bool _picking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    if (!auth.googleUsesOwnButton) {
      _ready = true;
      return;
    }
    if (isInAppBrowser) return;
    _tokens = auth.googleTokens.listen(
      (token) {
        // Màn đăng ký mở đè lên màn đăng nhập thì cả hai cùng nghe: chỉ màn trên cùng xử lý.
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) widget.onToken(token);
      },
      onError: (Object _) {
        if (mounted) setState(() => _error = 'Google báo lỗi. Vui lòng bấm lại.');
      },
    );
    unawaited(_prepare(auth));
  }

  Future<void> _prepare(AuthProvider auth) async {
    final error = await auth.prepareGoogle();
    if (!mounted) return;
    setState(() {
      _ready = error == null;
      _error = error;
    });
  }

  @override
  void dispose() {
    unawaited(_tokens?.cancel());
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    final picked = await context.read<AuthProvider>().pickGoogleAccount();
    if (!mounted) return;
    setState(() {
      _picking = false;
      _error = picked.errorOrNull;
    });
    if (picked.valueOrNull case final token?) widget.onToken(token);
  }

  @override
  Widget build(BuildContext context) {
    final webButton = context.read<AuthProvider>().googleUsesOwnButton;
    if (webButton && isInAppBrowser) {
      return const _Note('Google không cho đăng nhập trong trình duyệt của Zalo, Messenger hay Facebook. '
          'Mở trang này bằng Chrome hoặc Safari để dùng tài khoản Google.');
    }
    final busy = widget.busy || _picking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!webButton)
          CozyOutlineButton(
            label: busy ? 'Đang mở Google…' : 'Tiếp tục với Google',
            leading: Image.asset('assets/brand/google_g.png', width: 20, height: 20, excludeFromSemantics: true),
            height: 54,
            onPressed: busy ? null : _pick,
          )
        else if (_ready && !busy)
          const GoogleWebButton()
        else if (_error == null)
          const _Waiting(),
        if (_error case final error?) _Note(error),
      ],
    );
  }
}

/// Giữ chỗ bằng đúng chiều cao nút, để phần dưới không nhảy khi nút hiện ra.
class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: context.colors.textSecondary),
          ),
        ),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.ui(
                size: AppTypography.bodySmall, color: context.colors.textSecondary, height: 1.45),
          ),
        ),
      );
}
