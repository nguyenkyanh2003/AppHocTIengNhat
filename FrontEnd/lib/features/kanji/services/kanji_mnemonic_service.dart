import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Mẹo nhớ tự viết cho từng chữ Kanji, lưu trên máy theo từng tài khoản.
///
/// Không lên server: mẹo là ghi chú riêng, vài dòng mỗi chữ. Khoá theo
/// [userKey] để hai tài khoản trên một máy không thấy mẹo của nhau.
class KanjiMnemonicService {
  static const _prefix = 'kanji_mnemonics_v1';

  /// Mẹo dài hơn thế là thành bài luận; câu chuyện ngắn mới dễ nhớ.
  static const maxLength = 300;

  String _key(String userKey) => '$_prefix:$userKey';

  Future<Map<String, String>> _all(SharedPreferences prefs, String userKey) async {
    final raw = prefs.getString(_key(userKey));
    if (raw == null) return {};
    final decoded = jsonDecode(raw);
    return decoded is Map ? {for (final MapEntry(:key, :value) in decoded.entries) '$key': '$value'} : {};
  }

  Future<String?> load(String userKey, String kanjiId) async =>
      (await _all(await SharedPreferences.getInstance(), userKey))[kanjiId];

  /// Lưu mẹo của một chữ; chuỗi rỗng là xoá.
  Future<void> save(String userKey, String kanjiId, String text) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await _all(prefs, userKey);
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      all.remove(kanjiId);
    } else {
      all[kanjiId] = trimmed.length > maxLength ? trimmed.substring(0, maxLength) : trimmed;
    }
    if (!await prefs.setString(_key(userKey), jsonEncode(all))) {
      throw StateError('Không ghi được mẹo nhớ.');
    }
  }
}
