import 'package:flutter/material.dart';

import '../../../shared/widgets/cozy_done.dart';
import '../models/achievement.dart';

/// Ba con số đầu màn Thành tích, lấy thẳng từ server.
class AchievementSummary extends StatelessWidget {
  const AchievementSummary({super.key, required this.achievements});

  final MyAchievements achievements;

  @override
  Widget build(BuildContext context) {
    final percent = (achievements.completionRate * 100).round();

    return DoneStatRow(stats: [
      DoneStat('${achievements.completed}/${achievements.total}', 'Đã đạt'),
      DoneStat('$percent%', 'Hoàn thành'),
      DoneStat('${achievements.locked.length}', 'Chưa mở'),
    ]);
  }
}
