import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/user_streak.dart';

/// Câu mô tả trạng thái hôm nay.
///
/// Không bao giờ khẳng định chuỗi "sẽ đứt": người học có thể còn học trước nửa
/// đêm, và băng có thể che ngày nghỉ (spec §5.3). Chỉ nói điều đã chắc.
String streakStatusMessage(UserStreak streak) {
  if (streak.studiedToday) return 'Hôm nay bạn đã học. Làm tốt lắm!';
  if (streak.lastActivityDay == null) return 'Học bài đầu tiên để bắt đầu chuỗi ngày.';
  if (streak.currentStreak == 0) return 'Chuỗi đã dừng. Học hôm nay để bắt đầu lại.';
  if (streak.pendingFreezes > 0) {
    return 'Bạn đã nghỉ ${streak.pendingFreezes} ngày. Học hôm nay để băng che những ngày đó.';
  }
  return 'Hôm nay bạn chưa học.';
}

/// Chuỗi hiện tại, kỷ lục, số ngày đã học và trạng thái hôm nay.
class StreakHeroCard extends StatelessWidget {
  const StreakHeroCard({super.key, required this.streak});

  final UserStreak streak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: AppColors.streak,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // 続 (tiếp nối) thay emoji lửa: cùng kiểu ký hiệu chữ Hán với
                // Góc học tập, và không đổi hình theo hệ điều hành như emoji.
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    // Ký hiệu như một icon: không phóng theo cỡ chữ, để vừa vòng tròn.
                    child: Text('続',
                        textScaler: TextScaler.noScaling,
                        style: AppTypography.japaneseDisplay(
                            size: AppTypography.headline,
                            weight: FontWeight.w700,
                            color: AppColors.ink)),
                  ),
                ),
                AppGap.md,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${streak.currentStreak} ngày liên tiếp',
                        style: AppTypography.heroDisplay(
                          size: AppTypography.headline,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'Kỷ lục ${streak.longestStreak} ngày · Đã học ${streak.totalActiveDays} ngày',
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppGap.md,
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: AppRadius.mdAll,
              ),
              child: Text(
                streakStatusMessage(streak),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
