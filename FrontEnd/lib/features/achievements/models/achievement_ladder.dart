import 'achievement.dart';
import 'achievement_labels.dart';

/// Các huy hiệu cùng nhóm xếp thành bậc thang, mốc nhỏ tới mốc lớn: "Chuỗi
/// ngày" có 7, 14, 30 ngày... Người học thấy mình đang ở cấp mấy và còn bao xa
/// tới cấp sau, thay vì đọc một danh sách dài từng huy hiệu.
class AchievementLadder {
  AchievementLadder({required this.category, required List<UserAchievement> tiers})
      : tiers = [...tiers]..sort((a, b) =>
            a.achievement.requirementValue.compareTo(b.achievement.requirementValue));

  final String category;

  /// Mốc nhỏ trước.
  final List<UserAchievement> tiers;

  /// Số cấp đã đạt.
  int get level => tiers.where((tier) => tier.isCompleted).length;

  /// Cấp chưa đạt có mốc nhỏ nhất; `null` khi đã đạt hết.
  UserAchievement? get next {
    for (final tier in tiers) {
      if (!tier.isCompleted) return tier;
    }
    return null;
  }

  /// Cấp cao nhất đã đạt — màu của nó là màu huy chương của nhóm.
  UserAchievement? get best {
    for (final tier in tiers.reversed) {
      if (tier.isCompleted) return tier;
    }
    return null;
  }

  bool get isComplete => next == null;

  String get label => achievementCategoryLabels[category] ?? category;

  /// Biểu tượng của nhóm: của cấp cao nhất đã đạt, chưa đạt cấp nào thì của cấp đầu.
  String get icon => (best ?? tiers.first).achievement.icon;
}

/// Mỗi nhóm một bậc thang, theo thứ tự tab cũ; nhóm lạ (server thêm sau) xếp
/// cuối, nhóm không có huy hiệu nào thì bỏ.
List<AchievementLadder> achievementLadders(MyAchievements mine) {
  final byCategory = <String, List<UserAchievement>>{};
  for (final item in [...mine.earned, ...mine.locked]) {
    byCategory.putIfAbsent(item.achievement.category, () => []).add(item);
  }
  final known = achievementCategoryLabels.keys.where(byCategory.containsKey);
  final unknown = byCategory.keys.where((key) => !achievementCategoryLabels.containsKey(key));
  return [
    for (final category in [...known, ...unknown])
      AchievementLadder(category: category, tiers: byCategory[category]!),
  ];
}
