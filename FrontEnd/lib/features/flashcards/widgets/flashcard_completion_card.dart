import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/line_icon.dart';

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
    final perfect = againCount == 0;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.lg, 20, AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DoneHero(stamp: perfect ? '覚' : null, height: 220),
            const DoneHeadline(kicker: 'Học thẻ', title: 'Hoàn thành!'),
            AppGap.md,
            DoneNote(
              perfect ? 'Bạn nhớ cả $known từ ngay lần đầu.' : 'Bạn đã nhớ $known từ, học lại $againCount lượt.',
            ),
            AppGap.lg,
            DoneStatRow(stats: [
              DoneStat('$known', 'từ đã nhớ'),
              DoneStat('$againCount', 'lượt học lại'),
            ]),
            AppGap.xl,
            DoneActions(
              primary: 'Học lại từ đầu',
              primaryIcon: CozyIcon.undo,
              onPrimary: restartStudy,
              secondary: 'Thoát',
              onSecondary: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
