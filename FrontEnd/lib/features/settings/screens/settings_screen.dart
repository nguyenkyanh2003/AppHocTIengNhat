import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/theme_provider.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/delete_account_dialog.dart';
import '../../streaks/widgets/streak_settings_sheet.dart';
import '../models/user_settings.dart';
import '../providers/settings_provider.dart';
import '../widgets/settings_tiles.dart';

/// Cài đặt chung. Mọi lựa chọn có tác dụng ngay và tự lưu, không có nút Lưu;
/// ba công tắc thông báo nằm ở màn Cài đặt thông báo (một chỗ, không hai).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Lưu lên tài khoản; chưa tải được cài đặt thì lựa chọn chỉ có tác dụng trên
  /// máy này (giao diện vẫn đổi ngay), không lưu đè bằng mặc định.
  Future<void> _saveRemotely(BuildContext context, UserSettings Function(UserSettings current) edit) async {
    final provider = context.read<SettingsProvider>();
    if (!provider.isLoaded) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await provider.change(edit);
    if (error == null) return;
    messenger.showSnackBar(SnackBar(
      content: Text('Đã đổi trên máy này, chưa lưu được lên tài khoản: $error'),
      backgroundColor: AppColors.errorStrong,
    ));
  }

  Future<void> _changeTheme(BuildContext context, ThemeMode mode) async {
    await context.read<ThemeProvider>().setMode(mode);
    if (context.mounted) await _saveRemotely(context, (current) => current.copyWith(theme: ThemeProvider.valueOf(mode)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final themeMode = context.select<ThemeProvider, ThemeMode>((theme) => theme.mode);
    final settings = context.watch<SettingsProvider>().settings;
    final l10n = AppLocalizations.of(context);

    return AppScaffold(
      title: l10n.settings,
      body: ContentPaneList(
        maxWidth: AppContentWidth.dashboard,
        builder: (context, padding) => ListView(
          padding: padding,
          children: [
            SettingsGroup(title: l10n.accountInfo, children: [
              SettingsUserInfoTile(user: user),
              // Đổi mật khẩu là một cài đặt tài khoản, nên nó ở đây chứ không
              // phải một ô ngang hàng với "Hồ sơ" trên trang hub Tài khoản.
              // Tài khoản tạo bằng Google không có mật khẩu để đổi.
              if (user?.hasPassword ?? true)
                SettingsMenuTile(
                  icon: Icons.lock_outline,
                  title: 'Đổi mật khẩu',
                  onTap: () => context.push('/change-password'),
                ),
              // Server không cho tài khoản quản trị tự xoá, nên không hiện nút
              // chắc chắn sẽ bị từ chối.
              if (!auth.isAdmin)
                SettingsMenuTile(
                  icon: Icons.person_remove_outlined,
                  title: 'Xoá tài khoản',
                  subtitle: 'Xoá vĩnh viễn tài khoản và mọi dữ liệu học',
                  destructive: true,
                  onTap: () => showDeleteAccountDialog(context),
                ),
            ]),
            SettingsGroup(title: l10n.notifications, children: [
              SettingsMenuTile(
                icon: Icons.local_fire_department_outlined,
                title: l10n.dailyGoalAndReminder,
                onTap: () => showStreakSettingsSheet(context),
              ),
              SettingsMenuTile(
                icon: Icons.notifications_outlined,
                title: 'Thông báo, âm thanh, rung',
                subtitle: _notificationSummary(settings),
                onTap: () => context.push('/notification-settings'),
              ),
            ]),
            // App chỉ có tiếng Việt: lựa chọn English/日本語 cũ chỉ dịch được vài
            // màn, nên đã bỏ hẳn thay vì để người học chọn rồi thấy nửa nọ nửa kia.
            SettingsGroup(title: l10n.interface, children: [
              // Giao diện do máy quyết định và đổi ngay, kể cả khi mất mạng.
              SettingsDropdownTile<ThemeMode>(
                icon: Icons.contrast,
                title: l10n.interface,
                value: themeMode,
                items: [
                  DropdownMenuItem(value: ThemeMode.light, child: Text(l10n.light)),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text(l10n.dark)),
                  DropdownMenuItem(value: ThemeMode.system, child: Text(l10n.auto)),
                ],
                onChanged: (value) {
                  if (value != null) _changeTheme(context, value);
                },
              ),
            ]),
            SettingsGroup(title: l10n.other, children: [
              SettingsMenuTile(
                icon: Icons.help_outline,
                title: l10n.helpFeedback,
                onTap: () => context.push('/help'),
              ),
              SettingsMenuTile(
                icon: Icons.privacy_tip_outlined,
                title: l10n.privacyPolicy,
                onTap: () => context.push('/privacy'),
              ),
              SettingsMenuTile(
                icon: Icons.info_outline,
                title: l10n.aboutApp,
                onTap: () => context.push('/about'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  static String _notificationSummary(UserSettings settings) {
    if (!settings.notificationsEnabled) return 'Đang tắt';
    final extras = [if (settings.soundEnabled) 'âm thanh', if (settings.vibrateEnabled) 'rung'];
    return extras.isEmpty ? 'Đang bật, không kêu, không rung' : 'Đang bật, có ${extras.join(' và ')}';
  }
}
