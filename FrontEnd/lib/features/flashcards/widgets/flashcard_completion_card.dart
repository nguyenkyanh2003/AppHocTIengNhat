import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Học hết phiên: Yuzu chúc mừng, số từ đã nhớ và số lần phải học lại.
class FlashcardCompletionCard extends StatelessWidget {
  const FlashcardCompletionCard({
    super.key,
    required this.known,
    required this.againCount,
    required this.restartStudy,
  });

  final int known;
  final int againCount;
  final VoidCallback restartStudy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.xlAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const YuzuMascot(size: 120, semanticLabel: 'Mèo Yuzu chúc mừng'),
              AppGap.lg,
              Text('Hoàn thành!',
                  style: AppTypography.ui(size: AppTypography.headline, weight: FontWeight.w800, color: colors.textPrimary)),
              AppGap.sm,
              Text(
                againCount == 0
                    ? 'Bạn nhớ cả $known từ ngay lần đầu.'
                    : 'Bạn đã nhớ $known từ, học lại $againCount lượt.',
                textAlign: TextAlign.center,
                style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary, height: 1.5),
              ),
              AppGap.xl,
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Học lại từ đầu'),
                  onPressed: restartStudy,
                ),
              ),
              AppGap.sm,
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Thoát')),
            ],
          ),
        ),
      ),
    );
  }
}
