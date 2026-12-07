import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/kana_progress.dart';

/// Tiến độ thuộc mặt chữ lưu trên máy, theo từng tài khoản.
///
/// Không lên server: bảng chữ cái là chặng mở đầu, vài trăm byte mỗi người, và
/// không tính XP hay chuỗi ngày — mất khi đổi máy thì luyện lại vài phút là
/// xanh lại. Khoá theo [userKey] để hai tài khoản trên một máy không lẫn nhau.
class KanaProgressService {
  static const _prefix = 'kana_progress_v1';

  String _key(String userKey) => '$_prefix:$userKey';

  Future<KanaProgress> load(String userKey) async {
    final raw = (await SharedPreferences.getInstance()).getString(_key(userKey));
    return raw == null ? const KanaProgress() : KanaProgress.fromJson(jsonDecode(raw));
  }

  Future<void> save(String userKey, KanaProgress progress) async {
    final saved = await (await SharedPreferences.getInstance()).setString(_key(userKey), jsonEncode(progress.toJson()));
    if (!saved) throw StateError('Không ghi được tiến độ bảng chữ cái.');
  }
}
