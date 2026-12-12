import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_version.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/app_credits.dart';

const _appName = 'App Học Tiếng Nhật';

/// Về ứng dụng: phiên bản lấy từ bản build, nguồn nội dung theo yêu cầu giấy
/// phép, giấy phép của các thư viện mã nguồn mở.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return AppScaffold(
      title: 'Về ứng dụng',
      body: SingleChildScrollView(
        child: ContentPane(
          maxWidth: AppContentWidth.reading,
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_appName, style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
              const SizedBox(height: AppSpacing.xs),
              Text('Phiên bản $appVersionLabel', style: text.bodySmall?.copyWith(color: colors.textSecondary)),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Học tiếng Nhật cho người Việt, từ sơ cấp đến khoảng N3: bài học theo tình huống, từ vựng, '
                'kanji, ngữ pháp, ôn tập theo lịch, luyện nghe và thi thử JLPT.',
                style: text.bodyMedium?.copyWith(height: 1.6),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Nguồn nội dung'),
              const SizedBox(height: AppSpacing.sm),
              CozyPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, credit) in contentCredits.indexed) ...[
                      if (index > 0) Divider(height: 1, color: colors.border),
                      _CreditRow(credit),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              CozyOutlineButton(
                label: 'Giấy phép mã nguồn mở',
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: _appName,
                  applicationVersion: appVersionLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              CozyOutlineButton(
                label: 'Chính sách riêng tư',
                onPressed: () => context.push('/privacy'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreditRow extends StatelessWidget {
  const _CreditRow(this.credit);

  final ContentCredit credit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(credit.what, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(credit.source, style: text.bodyMedium?.copyWith(color: colors.textPrimary)),
          if (credit.terms case final terms?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(terms, style: text.bodySmall?.copyWith(color: colors.textSecondary)),
            ),
        ],
      ),
    );
  }
}
