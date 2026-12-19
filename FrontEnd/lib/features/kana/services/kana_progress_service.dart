import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/kana_progress.dart';

/// Tiến độ thuộc mặt chữ lưu trên máy, theo từng tài khoản.
///
/// Không lên server: bảng chữ cái là chặng mở đầu, vài trăm byte mỗi người, và
/// không tính XP hay chuỗi ngày — mất khi đổi máy thì luyện lại vài phút là
/// xanh lại. Khoá theo [userKey] để hai tài khoản trên một máy không lẫn nhau.
///
/// Người học thử chưa đăng nhập dùng khoá [guestKey]. Tài khoản đầu tiên đọc
/// tiến độ trên máy sau đó nhận luôn phần học thử, nên đăng ký xong không phải
/// luyện lại từ đầu.
class KanaProgressService {
  static const _prefix = 'kana_progress_v1';
  static const guestKey = 'guest';

  String _key(String userKey) => '$_prefix:$userKey';

  Future<KanaProgress> load(String userKey) async {
    final own = await _read(userKey);
    if (userKey == guestKey) return own;

    final trial = await _read(guestKey);
    if (trial.streaks.isEmpty) return own;
    final merged = own.mergedWith(trial);
    // Ghi được vào tài khoản rồi mới xoá bản học thử: lỗi giữa chừng thì lần
    // đọc sau gộp lại, không mất chữ nào.
    await save(userKey, merged);
    await (await SharedPreferences.getInstance()).remove(_key(guestKey));
    return merged;
  }

  Future<KanaProgress> _read(String userKey) async {
    final raw = (await SharedPreferences.getInstance()).getString(_key(userKey));
    return raw == null ? const KanaProgress() : KanaProgress.fromJson(jsonDecode(raw));
  }

  Future<void> save(String userKey, KanaProgress progress) async {
    final saved = await (await SharedPreferences.getInstance()).setString(_key(userKey), jsonEncode(progress.toJson()));
    if (!saved) throw StateError('Không ghi được tiến độ bảng chữ cái.');
  }
}
