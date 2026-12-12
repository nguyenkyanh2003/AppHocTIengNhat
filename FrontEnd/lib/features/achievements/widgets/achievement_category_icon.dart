import 'package:flutter/material.dart';

/// Icon nét của từng nhóm huy hiệu, trùng với icon của mục cùng tên ở các hub
/// (Từ vựng, Ngữ pháp, Kanji...), để người học nhận ra ngay huy hiệu thuộc
/// phần nào của app.
///
/// Huy hiệu không vẽ trường `icon` (emoji) trong dữ liệu nữa: emoji tô đặc
/// màu, mỗi nền tảng vẽ một kiểu, đứng cạnh icon nét trông như lấy từ app khác.
const achievementCategoryIcons = <String, IconData>{
  'vocabulary': Icons.spellcheck,
  'grammar': Icons.rule,
  'kanji': Icons.draw_outlined,
  'lesson': Icons.menu_book_outlined,
  'streak': Icons.local_fire_department_outlined,
  'xp': Icons.star_outline_rounded,
  'practice': Icons.quiz_outlined,
};

/// Nhóm lạ (admin vừa thêm, app chưa cập nhật) dùng chiếc cúp chung.
IconData achievementCategoryIcon(String? category) =>
    achievementCategoryIcons[category] ?? Icons.emoji_events_outlined;
