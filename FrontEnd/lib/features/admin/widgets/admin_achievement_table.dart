import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../achievements/models/achievement_labels.dart';
import '../../achievements/widgets/achievement_rarity.dart';
import '../models/admin_achievement.dart';
import 'admin_achievement_dialogs.dart';

/// Cột bảng thành tích trên vùng rộng; cùng dữ liệu với thẻ ở màn hẹp.
List<AdaptiveColumn<AdminAchievement>> adminAchievementColumns() => [
      AdaptiveColumn(
        label: 'Huy hiệu',
        minWidth: 220,
        cell: (context, a) => Text(
          a.definition.isActive ? a.definition.displayName : '${a.definition.displayName} (đang ẩn)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AdaptiveColumn(
        label: 'Nhóm',
        width: 120,
        cell: (context, a) => Text(achievementCategoryLabels[a.definition.category] ?? a.definition.category),
      ),
      AdaptiveColumn(
        label: 'Độ hiếm',
        width: 120,
        cell: (context, a) => Align(
          alignment: Alignment.centerLeft,
          child: AchievementRarityChip(a.definition.rarity),
        ),
      ),
      _number('Cần đạt', 80, (a) => a.definition.requirementValue),
      _number('XP', 72, (a) => a.definition.xpReward),
      _number('Đã mở', 72, (a) => a.unlocked),
      AdaptiveColumn(
        label: 'Thao tác',
        width: 96,
        alignEnd: true,
        cell: (context, a) => PopupMenuButton<VoidCallback>(
          tooltip: 'Thao tác',
          onSelected: (action) => action(),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: () => showAchievementFormDialog(context, initial: a.definition),
              child: const Text('Sửa'),
            ),
            PopupMenuItem(
              value: () => showAchievementFormDialog(context, initial: a.definition, asCopy: true),
              child: const Text('Nhân bản'),
            ),
            PopupMenuItem(
              value: () => confirmDeleteAchievement(context, a),
              child: Text('Xoá', style: TextStyle(color: context.colors.error)),
            ),
          ],
        ),
      ),
    ];

AdaptiveColumn<AdminAchievement> _number(String label, double width, int Function(AdminAchievement a) value) =>
    AdaptiveColumn(label: label, width: width, alignEnd: true, cell: (context, a) => Text('${value(a)}'));
