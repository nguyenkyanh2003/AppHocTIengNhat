import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Ngày dạng d/m/yyyy; chưa có thì hiện [missing].
String profileDate(DateTime? value, {String missing = 'Chưa cập nhật'}) =>
    value == null ? missing : '${value.day}/${value.month}/${value.year}';

/// Trạng thái tài khoản bằng lời, thay cho mã thô từ server.
String profileStatus(String? status) => switch (status) {
      null || 'active' => 'Đang hoạt động',
      'inactive' => 'Tạm ngưng',
      'banned' || 'locked' => 'Đã khoá',
      _ => status,
    };

/// Một nhóm thông tin trên trang hồ sơ: nhãn mục nhỏ, rồi các dòng cách nhau
/// bằng đường kẻ mảnh như trang sổ.
class ProfileInfoCard extends StatelessWidget {
  const ProfileInfoCard({super.key, required this.title, required this.rows});

  final String title;
  final List<ProfileInfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
          child: SectionLabel(title),
        ),
        CozyPanel(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0) Divider(height: 1, color: context.colors.border),
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Một dòng nhãn – giá trị có biểu tượng.
class ProfileInfoRow extends StatelessWidget {
  const ProfileInfoRow(this.icon, this.label, this.value, {super.key});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
