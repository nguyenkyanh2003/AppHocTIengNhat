import 'package:shared_preferences/shared_preferences.dart';

/// Chặng ôn đã qua, lưu trên máy theo từng tài khoản.
///
/// Không lên server: chặng ôn không tính XP hay chuỗi ngày, chỉ là cột mốc để
/// người học thấy mình đã ôn lại nhóm bài nào. Đổi máy thì làm lại vài phút.
class CheckpointProgressService {
  static const _prefix = 'roadmap_checkpoints_v1';

  String _key(String userKey) => '$_prefix:$userKey';

  Future<Set<String>> passed(String userKey) async =>
      ((await SharedPreferences.getInstance()).getStringList(_key(userKey)) ?? const []).toSet();

  Future<void> markPassed(String userKey, String checkpointKey) async {
    final current = await passed(userKey);
    if (!current.add(checkpointKey)) return;
    final saved = await (await SharedPreferences.getInstance()).setStringList(_key(userKey), current.toList()..sort());
    if (!saved) throw StateError('Không lưu được chặng ôn.');
  }
}
