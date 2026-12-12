import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/privacy_policy.dart';

/// Chính sách riêng tư. Mở được cả khi chưa đăng nhập: màn đăng ký dẫn tới đây.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    return AppScaffold(
      title: 'Chính sách riêng tư',
      body: SingleChildScrollView(
        child: ContentPane(
          maxWidth: AppContentWidth.reading,
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cập nhật ngày ${PrivacyPolicy.updated}',
                style: text.bodySmall?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(PrivacyPolicy.intro, style: text.bodyLarge?.copyWith(height: 1.6)),
              for (final section in PrivacyPolicy.sections) ...[
                const SizedBox(height: AppSpacing.xl),
                Semantics(header: true, child: Text(section.title, style: text.titleMedium)),
                const SizedBox(height: AppSpacing.sm),
                for (final paragraph in section.paragraphs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(paragraph, style: text.bodyMedium?.copyWith(height: 1.6)),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
