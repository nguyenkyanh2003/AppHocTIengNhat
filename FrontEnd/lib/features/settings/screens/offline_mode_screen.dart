import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/offline_cache.dart';
import '../providers/offline_mode_provider.dart';
import '../services/offline_cache_service.dart';
import '../widgets/offline_mode_widgets.dart';

/// Bản tải về máy để học khi mất mạng. [service] chỉ để test truyền service giả.
class OfflineModeScreen extends StatelessWidget {
  const OfflineModeScreen({super.key, this.service});

  final OfflineCacheService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OfflineModeProvider(service: service)..load(),
      child: const _OfflineModeView(),
    );
  }
}

class _OfflineModeView extends StatelessWidget {
  const _OfflineModeView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OfflineModeProvider>();
    return AppScaffold(
      title: 'Chế độ ngoại tuyến',
      body: ContentWidthLimit(
        child: AsyncView<OfflineCacheStatus>(
          state: provider.state,
          onRetry: provider.load,
          builder: (context, status) => _OfflineModeBody(status: status, busy: provider.isBusy),
        ),
      ),
    );
  }
}

class _OfflineModeBody extends StatelessWidget {
  const _OfflineModeBody({required this.status, required this.busy});

  final OfflineCacheStatus status;
  final bool busy;

  /// Mỗi trạng thái chỉ có một nút chính. Chưa tải gì thì nút chính là tải về;
  /// đã có bản tải thì nút chính là cập nhật bản đó, còn tải thêm nhóm khác chỉ
  /// là liên kết phụ. Trước đây "Tải nội dung" và "Đồng bộ cache ngay" đứng cạnh
  /// nhau, cùng cỡ, người học không biết bấm cái nào.
  @override
  Widget build(BuildContext context) {
    final provider = context.read<OfflineModeProvider>();
    final hasCache = !status.isEmpty;

    return ListView(
      padding: AppSpacing.page,
      children: [
        if (busy) const LinearProgressIndicator(),
        OfflineStatusCard(enabled: status.enabled, onChanged: busy ? null : provider.setEnabled),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Bản đã tải về máy'),
        const SizedBox(height: AppSpacing.sm),
        OfflineCacheInfoCard(status: status),
        const SizedBox(height: AppSpacing.lg),
        if (hasCache) ...[
          CozyPrimaryButton(
            label: 'Cập nhật bản đã tải',
            height: 50,
            fontSize: AppTypography.body,
            onPressed: busy ? null : () => _report(context, provider.sync()),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              CozyTextLink(label: 'Tải thêm nhóm nội dung', onPressed: busy ? null : () => _download(context)),
              CozyTextLink(
                label: 'Xoá bản đã tải',
                color: context.colors.error,
                onPressed: busy ? null : () => _clear(context),
              ),
            ],
          ),
        ] else
          CozyPrimaryButton(
            label: 'Tải nội dung về máy',
            height: 50,
            fontSize: AppTypography.body,
            onPressed: busy ? null : () => _download(context),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Tải bài học, mọi bộ từ vựng, Kanji và ngữ pháp của trình độ bạn chọn. '
          'Video và âm thanh vẫn cần kết nối mạng.',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textSecondary, height: 1.5),
        ),
      ],
    );
  }

  Future<void> _download(BuildContext context) async {
    final provider = context.read<OfflineModeProvider>();
    final selection = await showOfflineDownloadDialog(
      context,
      level: Provider.of<AuthProvider?>(context, listen: false)?.user?.currentLevel,
    );
    if (selection == null || !context.mounted) return;
    await _report(context, provider.download(selection));
  }

  Future<void> _clear(BuildContext context) async {
    final provider = context.read<OfflineModeProvider>();
    if (!await confirmClearOfflineCache(context) || !context.mounted) return;
    await _report(context, provider.clear());
  }

  Future<void> _report(BuildContext context, Future<OfflineActionResult> action) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action;
    if (!context.mounted || !messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? AppColors.successStrong : AppColors.errorStrong,
      ),
    );
  }
}
