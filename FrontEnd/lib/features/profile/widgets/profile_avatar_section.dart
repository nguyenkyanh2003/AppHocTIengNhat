import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Đầu trang hồ sơ: ảnh đại diện (kèm nút đổi ảnh), tên, tên và tên đăng
/// nhập — như trang đầu cuốn sổ có dán ảnh.
class ProfileAvatarSection extends StatelessWidget {
  const ProfileAvatarSection({
    super.key,
    required this.user,
    required this.selectedImageBytes,
    required this.isUploading,
    required this.pickAndUploadAvatar,
  });

  final User user;
  final Uint8List? selectedImageBytes;
  final bool isUploading;
  final Future<void> Function() pickAndUploadAvatar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = user.fullName?.trim();
    final hasImage = selectedImageBytes != null || user.avatar != null;

    return CozyPanel(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.lg),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colors.sand, width: 3)),
                child: CircleAvatar(
                  radius: 52,
                  backgroundImage: selectedImageBytes != null
                      ? MemoryImage(selectedImageBytes!)
                      : (user.avatar != null ? NetworkImage(user.avatar!) : null) as ImageProvider?,
                  backgroundColor: colors.tint,
                  child: hasImage
                      ? null
                      : Text(
                          _initial(user),
                          style: AppTypography.heroDisplay(size: AppTypography.display, color: colors.primaryStrong),
                        ),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                // Viền nền tách nút khỏi ảnh; IconButton lo nhãn, tooltip và focus.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surface, width: 3),
                  ),
                  child: IconButton.filled(
                    tooltip: 'Đổi ảnh đại diện',
                    onPressed: isUploading ? null : pickAndUploadAvatar,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.action,
                      disabledBackgroundColor: colors.action,
                      foregroundColor: colors.onAction,
                      minimumSize: const Size.square(40),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                    ),
                    icon: isUploading
                        ? SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: colors.onAction),
                          )
                        : const Icon(Icons.photo_camera_outlined, size: 20),
                  ),
                ),
              ),
            ],
          ),
          AppGap.lg,
          Text(
            name == null || name.isEmpty ? user.username : name,
            textAlign: TextAlign.center,
            style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary),
          ),
          AppGap.xs,
          Text(
            '@${user.username}',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Chữ cái đầu của tên, cùng cách lấy với bảng xếp hạng và trang quản trị.
String _initial(User user) {
  final name = user.fullName?.trim() ?? '';
  final source = name.isEmpty ? user.username : name;
  return source.isEmpty ? '?' : source.characters.first.toUpperCase();
}
