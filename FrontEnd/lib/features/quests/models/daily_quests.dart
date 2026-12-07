/// Một nhiệm vụ trong ngày, đọc từ `GET /quest/today`.
class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.title,
    required this.progress,
    required this.goal,
    required this.completed,
  });

  factory DailyQuest.fromJson(Map<String, dynamic> json) => DailyQuest(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        progress: (json['progress'] as num?)?.toInt() ?? 0,
        goal: (json['goal'] as num?)?.toInt() ?? 1,
        completed: json['completed'] == true,
      );

  /// `lesson_items`, `exercise`, `review`, `lesson_complete` hoặc `xp_goal`.
  final String id;
  final String title;
  final int progress;
  final int goal;
  final bool completed;

  double get ratio => goal <= 0 ? 1 : (progress / goal).clamp(0, 1).toDouble();
}

/// Ba nhiệm vụ của hôm nay và trạng thái phần thưởng.
class DailyQuests {
  const DailyQuests({
    required this.day,
    required this.quests,
    required this.rewardXp,
    required this.allCompleted,
    required this.claimed,
  });

  factory DailyQuests.fromJson(Map<String, dynamic> json) => DailyQuests(
        day: json['day']?.toString() ?? '',
        quests: [
          for (final item in (json['quests'] as List? ?? const []).whereType<Map>())
            DailyQuest.fromJson(Map<String, dynamic>.from(item)),
        ],
        rewardXp: (json['reward_xp'] as num?)?.toInt() ?? 0,
        allCompleted: json['all_completed'] == true,
        claimed: json['claimed'] == true,
      );

  /// Khoá ngày `YYYY-MM-DD` theo giờ Việt Nam do server tính.
  final String day;
  final List<DailyQuest> quests;
  final int rewardXp;
  final bool allCompleted;
  final bool claimed;

  int get completedCount => quests.where((quest) => quest.completed).length;

  /// Xong cả ba mà chưa nhận: lúc duy nhất nút nhận thưởng bấm được.
  bool get canClaim => allCompleted && !claimed;
}

/// Kết quả bấm nhận thưởng: trạng thái mới cùng số XP vừa cộng (0 khi đã
/// nhận từ trước, ví dụ ở thiết bị khác).
class QuestClaim {
  const QuestClaim({required this.quests, required this.xpAwarded});

  factory QuestClaim.fromJson(Map<String, dynamic> json) => QuestClaim(
        quests: DailyQuests.fromJson(json),
        xpAwarded: (json['xp_awarded'] as num?)?.toInt() ?? 0,
      );

  final DailyQuests quests;
  final int xpAwarded;
}
