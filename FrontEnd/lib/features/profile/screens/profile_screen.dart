import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../../auth/providers/auth_provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/hub_tile.dart';
import '../../../shared/widgets/line_icon.dart';
import '../widgets/edit_profile_dialog.dart';
import '../widgets/profile_avatar_section.dart';
import '../widgets/profile_info_card.dart';
import '../../../core/state/view_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _selectedImageBytes;
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return AppScaffold(
      title: 'Hồ sơ',
      actions: [
        IconButton(
          icon: const LineIcon(CozyIcon.pencil, size: 22),
          onPressed:
              user == null ? null : () => showEditProfileDialog(context, user),
          tooltip: 'Chỉnh sửa thông tin',
        ),
      ],
      body: ContentWidthLimit(
        child: user == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async {
                  await authProvider.refreshUser();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã cập nhật thông tin'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xxl),
                  child: Column(
                    children: [
                      ProfileAvatarSection(
                          user: user,
                          selectedImageBytes: _selectedImageBytes,
                          isUploading: _isUploading,
                          pickAndUploadAvatar: _pickAndUploadAvatar),
                      AppGap.md,
                      // XP, chuỗi ngày và số từ đã học chỉ nằm ở trang Tiến độ: cùng con
                      // số ở nhiều màn thì người học không biết tin màn nào.
                      CozyPanel(
                        radius: 18,
                        padding: EdgeInsets.zero,
                        child: HubListRow(
                          label: 'Tiến độ học · trình độ ${user.currentLevel ?? 'N5'}',
                          subtitle: 'XP, chuỗi ngày, số từ và Kanji đã học',
                          icon: Icons.insights_outlined,
                          divider: false,
                          onTap: () => context.go('/progress'),
                        ),
                      ),
                      AppGap.xl,
                      ProfileInfoCard(title: 'Thông tin cơ bản', rows: [
                        ProfileInfoRow(Icons.person_outline, 'Họ tên', user.fullName ?? 'Chưa cập nhật'),
                        ProfileInfoRow(Icons.alternate_email, 'Tên đăng nhập', user.username),
                        ProfileInfoRow(Icons.mail_outline, 'Email', user.email),
                        ProfileInfoRow(Icons.phone_outlined, 'Số điện thoại', user.phone ?? 'Chưa cập nhật'),
                        ProfileInfoRow(Icons.cake_outlined, 'Ngày sinh', profileDate(user.dateOfBirth)),
                        ProfileInfoRow(Icons.wc_outlined, 'Giới tính', user.gender ?? 'Chưa cập nhật'),
                      ]),
                      AppGap.xl,
                      ProfileInfoCard(title: 'Tài khoản', rows: [
                        ProfileInfoRow(Icons.verified_user_outlined, 'Trạng thái', profileStatus(user.status)),
                        ProfileInfoRow(Icons.calendar_today_outlined, 'Ngày tạo', profileDate(user.createdAt)),
                        ProfileInfoRow(
                          Icons.login,
                          'Đăng nhập gần nhất',
                          profileDate(user.lastLogin, missing: 'Chưa có dữ liệu'),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        if (!mounted) return;
        setState(() {
          _selectedImageBytes = bytes;
          _isUploading = true;
        });

        // Upload to server
        final error = await context.read<AuthProvider>().uploadAvatar(bytes, image.name);

        if (mounted) {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error ?? 'Đã cập nhật ảnh đại diện thành công!'),
            backgroundColor: error == null ? AppColors.successStrong : AppColors.errorStrong,
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi chọn ảnh: ${userMessageOf(e)}')),
        );
        setState(() => _isUploading = false);
      }
    }
  }
}
