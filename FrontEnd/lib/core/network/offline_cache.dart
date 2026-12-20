import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Mỗi đường dẫn có một bản ghi riêng. Mở một trang chỉ giải mã trang đó,
/// không cần đọc và ghi lại JSON của cả kho sau mỗi phản hồi.
class OfflineCache {
  static const _enabledKey = 'offline_mode_enabled';
  static const storageKey = 'offline_content_cache_v2';
  static const _oldKey = 'offline_content_cache_v1';
  static const _prefix = 'offline_content_cache_v3:';
  /// Đủ cho một lượt tải trọn trình độ (khoảng 120 gói) cộng các trang mở thêm.
  static const maxEntries = 250;

  static final OfflineCache _instance = OfflineCache._internal();

  factory OfflineCache() => _instance;
  OfflineCache._internal();

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
  }

  // Xếp hàng thao tác trên đĩa, kể cả khi xoá lúc đăng xuất. Một lần ghi
  // thất bại không được chặn các lần sau. Không giữ khoá trong lúc gọi mạng.
  Future<void>? _pending;

  Future<T> _run<T>(Future<T> Function(SharedPreferences) action, {bool migrate = true}) {
    final previous = _pending;
    Future<T> execute() async {
      if (previous != null) await previous;
      final prefs = await SharedPreferences.getInstance();
      if (migrate) await _migrate(prefs);
      return action(prefs);
    }

    final result = execute();
    late final Future<void> done;
    done = result.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(done, _pending)) _pending = null;
    });
    _pending = done;
    return result;
  }

  Iterable<String> _entries(SharedPreferences prefs) => prefs.getKeys().where((key) => key.startsWith(_prefix));

  // Dòng đầu là thời điểm ghi. Chọn mục cũ nhất mà không giải mã nội dung.
  int _timestamp(String? record) {
    if (record == null) return 0;
    final end = record.indexOf('\n');
    return end < 0 ? 0 : int.tryParse(record.substring(0, end)) ?? 0;
  }

  Future<dynamic> read(String key) => _run((prefs) async {
        final name = '$_prefix$key';
        final record = prefs.get(name);
        if (record is! String) return null;
        try {
          if (_timestamp(record) > 0) {
            return jsonDecode(record.substring(record.indexOf('\n') + 1));
          }
        } on FormatException {
          // Chỉ bỏ gói hỏng, các gói còn lại vẫn đọc được.
        }
        await prefs.remove(name);
        return null;
      });

  /// Mục [id] trong các danh sách đã lưu của [collection], dạng `{ data }` như
  /// phản hồi chi tiết. Chỉ giải mã bản ghi có chứa [id].
  Future<dynamic> findListed(String collection, String id) => _run((prefs) async {
        for (final name in _entries(prefs)) {
          final record = name.startsWith('$_prefix$collection') ? prefs.getString(name) : null;
          if (record == null || !record.contains('"$id"')) continue;
          try {
            final response = jsonDecode(record.substring(record.indexOf('\n') + 1));
            final data = response is Map ? response['data'] : null;
            final items = data is Map ? data['words'] : data;
            if (items is! List) continue;
            for (final item in items) {
              if (item is Map && item['_id'] == id) return {'data': item};
            }
          } on FormatException {
            continue;
          }
        }
        return null;
      });

  Future<void> remove(String key) => _run((prefs) async {
        final name = '$_prefix$key';
        if (prefs.containsKey(name)) await prefs.remove(name);
      });

  Future<void> write(String key, dynamic value) {
    final record = '${DateTime.now().microsecondsSinceEpoch}\n${jsonEncode(value)}';
    return _run((prefs) async {
      final name = '$_prefix$key';
      if (!await prefs.setString(name, record)) {
        throw StateError('Không lưu được nội dung ngoại tuyến.');
      }
      final keys = _entries(prefs).toList();
      if (keys.length <= maxEntries) return;
      keys.remove(name);
      final times = {for (final k in keys) k: _timestamp(prefs.getString(k))};
      keys.sort((a, b) => times[a]!.compareTo(times[b]!));
      for (final old in keys.take(keys.length + 1 - maxEntries)) {
        await prefs.remove(old);
      }
    });
  }

  Future<List<String>> keys() => _run((prefs) async => [
        for (final key in _entries(prefs)) key.substring(_prefix.length),
      ]);

  Future<Map<String, dynamic>> info() => _run((prefs) async {
        var latest = 0;
        var bytes = 0;
        final keys = _entries(prefs).toList();
        for (final key in keys) {
          final record = prefs.getString(key) ?? '';
          final time = _timestamp(record);
          if (time > latest) latest = time;
          bytes += utf8.encode(record).length;
        }
        return {
          'items': keys.length,
          'bytes': bytes,
          'lastSync': latest == 0 ? null : DateTime.fromMicrosecondsSinceEpoch(latest),
        };
      });

  Future<void> clear() => _run((prefs) async {
        for (final key in [_oldKey, storageKey, ..._entries(prefs)]) {
          if (!prefs.containsKey(key)) continue;
          await prefs.remove(key);
        }
      }, migrate: false);

  Future<void> _migrate(SharedPreferences prefs) async {
    if (prefs.containsKey(_oldKey)) await prefs.remove(_oldKey);
    final encoded = prefs.get(storageKey);
    if (encoded == null) return;
    dynamic old;
    try {
      if (encoded is String) old = jsonDecode(encoded);
    } on FormatException {
      // v2 hỏng: bỏ bản cũ và vẫn cho phép ghi mới.
    }
    if (old is Map) {
      for (final entry in old.entries) {
        final item = entry.value;
        final name = '$_prefix${entry.key}';
        if (item is! Map || !item.containsKey('data') || prefs.containsKey(name)) continue;
        final date = DateTime.tryParse('${item['cachedAt']}') ?? DateTime.now();
        if (!await prefs.setString(name, '${date.microsecondsSinceEpoch}\n${jsonEncode(item['data'])}')) {
          throw StateError('Không chuyển được nội dung ngoại tuyến.');
        }
      }
    }
    await prefs.remove(storageKey);
  }
}
