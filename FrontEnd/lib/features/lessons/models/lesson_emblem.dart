import 'lesson.dart';

/// Chữ Hán đại diện cho tình huống của bài — con dấu mỗi bài mang trên Lộ trình,
/// Trang chủ và màn kết thúc bài.
const Map<String, String> _situationEmblems = {
  'self_introduction': '人',
  'daily_life': '日',
  'supermarket': '買',
  'convenience_store': '店',
  'shopping': '買',
  'directions': '道',
  'train': '駅',
  'bus': '車',
  'hospital': '病',
  'pharmacy': '薬',
  'city_hall': '役',
  'bank': '金',
  'post_office': '郵',
  'restaurant': '食',
  'school': '学',
  'part_time_job': '働',
  'workplace': '社',
  'neighborhood': '町',
  'phone_call': '話',
  'real_estate': '家',
  'emergency': '急',
  'events': '祭',
  'library': '本',
  'job_hunting': '職',
};

/// Bài không có tình huống (bài ngữ pháp thuần) lấy lần lượt các chữ N5 cơ bản
/// theo thứ tự bài, để hai bài liền nhau không mang cùng một dấu.
const List<String> _basicEmblems = [
  '人', '何', '所', '時', '行', '食', '家', '買', '天', '友', '休', '道',
  '山', '川', '水', '火', '木', '金', '土', '月', '花', '空', '雨', '名',
];

/// Chữ Hán làm "con dấu" của [lesson]. Chỉ để trang trí: trình đọc màn hình
/// không đọc chữ này.
String lessonEmblem(Lesson lesson) =>
    _situationEmblems[lesson.situation] ??
    _basicEmblems[(lesson.order - 1).abs() % _basicEmblems.length];
