import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../lessons/models/lesson_level.dart';
import '../providers/auth_provider.dart';
import '../widgets/register_level_footer.dart';
import '../widgets/register_steps.dart';

/// Lần đầu vào bằng Google: chọn trình độ rồi tạo tài khoản, không hỏi tên đăng nhập
/// hay mật khẩu. Tài khoản Google vừa chọn nằm ở [AuthProvider.pendingGoogleSignup];
/// không có (tải lại trang) thì router đưa về màn đăng nhập.
class GoogleSignupScreen extends StatefulWidget {
  const GoogleSignupScreen({super.key});

  @override
  State<GoogleSignupScreen> createState() => _GoogleSignupScreenState();
}

class _GoogleSignupScreenState extends State<GoogleSignupScreen> {
  late final _account = context.read<AuthProvider>().pendingGoogleSignup;
  String _level = kJlptLevels.first;
  bool _busy = false;
  String? _error;

  void _back() => context.canPop() ? context.pop() : context.go('/login');

  Future<void> _create() async {
    final account = _account;
    if (account == null) return _back();
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AuthProvider>().signInWithGoogle(account.idToken, level: _level);
    // Tạo xong là đã đăng nhập: router tự đưa vào trang chủ.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = result.errorOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Chọn trình độ',
      chromeless: true,
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(children: [
          ContentWidthLimit(
            maxWidth: AppContentWidth.form,
            child: RegisterStepBar(step: 1, onBack: _back),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: ContentPane(
                maxWidth: AppContentWidth.form,
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RegisterLevelStep(level: _level, onChanged: (level) => setState(() => _level = level)),
                    const SizedBox(height: AppSpacing.lg),
                    if (_account case final account?)
                      Text('Tài khoản Google: ${account.email}',
                          textAlign: TextAlign.center,
                          style: AppTypography.ui(
                              size: AppTypography.bodySmall, color: context.colors.textSecondary)),
                  ],
                ),
              ),
            ),
          ),
          RegisterLevelFooter(level: _level, error: _error, busy: _busy, onPressed: _create),
        ]),
      ),
    );
  }
}
