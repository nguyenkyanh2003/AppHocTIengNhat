import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/core/network/offline_cache.dart';

void main() {
  test('năm phản hồi cùng lúc giữ đủ năm cấp và xoá không bị ghi muộn', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = OfflineCache();
    await Future.wait([for (var n = 1; n <= 5; n++) cache.write('/exercise/level/N$n', n)]);
    for (var n = 1; n <= 5; n++) {
      expect(await cache.read('/exercise/level/N$n'), n);
    }
    await Future.wait([cache.write('/lesson', 1), cache.clear()]);
    expect(await cache.keys(), isEmpty);
  });

  test('nâng cấp v2 giữ dữ liệu đã tải và chỉ giữ các mục mới nhất', () async {
    SharedPreferences.setMockInitialValues({
      OfflineCache.storageKey: jsonEncode({
        '/old': {'cachedAt': '2020-01-01T00:00:00Z', 'data': ['旧']},
      }),
    });
    final cache = OfflineCache();
    expect(await cache.read('/old'), ['旧']);
    await Future.wait([for (var n = 0; n < OfflineCache.maxEntries; n++) cache.write('/page$n', n)]);
    expect(await cache.read('/old'), isNull);
    expect((await cache.info())['items'], OfflineCache.maxEntries);
    expect(await cache.read('/page49'), 49);
  });

  test('bản lưu dạng phản hồi cũ (v1) không bao giờ được đọc, và bị xoá khỏi máy', () async {
    SharedPreferences.setMockInitialValues({
      'offline_content_cache_v1': jsonEncode({
        '/lesson': {
          'cachedAt': '2026-09-01T00:00:00.000Z',
          'data': {'lessons': []},
        },
      }),
    });
    final cache = OfflineCache();

    expect(await cache.read('/lesson'), isNull);
    expect(await cache.keys(), isEmpty);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('offline_content_cache_v1'), isFalse);
  });

  test('bản lưu mới đọc lại được đúng phản hồi đã ghi', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = OfflineCache();

    await cache.write('/lesson?page=1', {'data': [], 'total': 0});

    expect(await cache.read('/lesson?page=1'), {'data': [], 'total': 0});
    expect(OfflineCache.storageKey, isNot('offline_content_cache_v1'));
  });
}
