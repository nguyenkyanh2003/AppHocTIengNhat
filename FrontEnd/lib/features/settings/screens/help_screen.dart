import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_brand.dart';
import '../../../app/app_version.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/help_faq.dart';
import '../widgets/help_contact_card.dart';
import '../widgets/help_dialogs.dart';
import '../widgets/help_tiles.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppScaffold(
      title: 'Trợ giúp',
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
        child: ContentPane(
          maxWidth: AppContentWidth.dashboard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Đầu trang: Yuzu ló đầu hỏi han, thay cho khối màu đặc.
              CozyPanel(
                radius: 24,
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.sm, AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chúng tôi có thể giúp gì cho bạn?',
                            style: AppTypography.heroDisplay(size: AppTypography.title, color: colors.textPrimary),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tìm câu trả lời nhanh, hoặc gửi câu hỏi cho quản trị viên',
                            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const ExcludeSemantics(child: YuzuMascot(pose: YuzuPose.peek, size: 84, semanticLabel: 'Mèo Yuzu')),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tiles = [
                    HelpQuickActionCard(
                      icon: Icons.chat_bubble_outline,
                      title: 'Gửi câu hỏi',
                      subtitle: 'Quản trị viên trả lời',
                      color: AppColors.primary,
                      onTap: () => showHelpQuestionDialog(context),
                    ),
                    HelpQuickActionCard(
                      icon: Icons.bug_report_outlined,
                      title: 'Báo lỗi',
                      subtitle: 'Gửi báo cáo lỗi',
                      color: AppColors.warning,
                      onTap: () => showHelpBugReportDialog(context),
                    ),
                    HelpQuickActionCard(
                      icon: Icons.lightbulb_outline,
                      title: 'Góp ý',
                      subtitle: 'Đề xuất tính năng',
                      color: AppColors.success,
                      onTap: () => showHelpFeedbackDialog(context),
                    ),
                    HelpQuickActionCard(
                      icon: Icons.info_outline,
                      title: 'Về ứng dụng',
                      subtitle: 'Phiên bản và nguồn nội dung',
                      color: AppColors.grammar,
                      onTap: () => context.push('/about'),
                    ),
                  ];
                  // Bốn ô một hàng khi đủ rộng, hai ô một hàng trên điện thoại.
                  final perRow = constraints.maxWidth >= 640 ? 4 : 2;
                  return Column(
                    spacing: AppSpacing.md,
                    children: [
                      for (var i = 0; i < tiles.length; i += perRow)
                        // Ô cùng hàng cao bằng nhau dù phụ đề một ô xuống hai dòng.
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.md,
                            children: [for (final tile in tiles.skip(i).take(perRow)) Expanded(child: tile)],
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Câu hỏi thường gặp'),
              const SizedBox(height: AppSpacing.sm),
              CozyPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < helpFaqItems.length; i++) ...[
                      if (i > 0) const Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                      HelpFaqTile(item: helpFaqItems[i]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const HelpContactCard(),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: Column(
                  children: [
                    Text(
                      appName,
                      style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Phiên bản $appVersionLabel',
                      style: AppTypography.ui(size: AppTypography.caption, color: colors.textDisabled),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
