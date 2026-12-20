import 'dart:convert';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/offline_cache.dart';
import 'package:apphoctiengnnhat/features/grammar/services/grammar_service.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';
import 'package:apphoctiengnnhat/features/lessons/services/lesson_service.dart';
import 'package:apphoctiengnnhat/features/settings/models/offline_cache.dart';
import 'package:apphoctiengnnhat/features/settings/services/offline_cache_service.dart';
import 'package:apphoctiengnnhat/features/vocabulary/services/vocabulary_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Máy chủ giả; [offline] thì mọi yêu cầu hỏng như lúc mất mạng.
  http.Client server({required bool Function() offline, List<String>? requests}) => MockClient((request) async {
        if (offline()) return http.Response('unavailable', 503);
        final uri = request.url;
        requests?.add('$uri'.split('/api').last);
        const lesson = {'_id': 'b1', 'title': 'Đi tàu', 'level': 'N4'};
        const set = {'id': 'N4.trip.1', 'level': 'N4', 'title': 'Du lịch', 'part': 1, 'partCount': 1, 'wordCount': 1};
        const word = {'_id': 'v1', 'word': '旅', 'hiragana': 'たび', 'meaning': 'chuyến đi', 'level': 'N4'};
        return http.Response.bytes(
            utf8.encode(jsonEncode({
              'data': switch (uri.path) {
                '/api/lesson' => [lesson],
                '/api/lesson/b1' => lesson,
                '/api/vocabulary/sets' => [set],
                '/api/vocabulary/sets/N4.trip.1' => {...set, 'words': [word]},
                '/api/kanji' => [{'_id': 'k1', 'character': '旅', 'level': 'N4'}],
                '/api/grammar' => [{'_id': 'g1', 'structure': '〜ながら', 'level': 'N4'}],
                _ => [],
              },
              'totalPages': 2,
              'page': int.parse(uri.queryParameters['page'] ?? '1'),
            })),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });

  test('tải theo trình độ rồi mất mạng: mở được mọi màn học của trình độ đó', () async {
    var offline = false;
    await http.runWithClient(() async {
      expect(await OfflineCacheService().download(const OfflineContentSelection(level: 'N4')), 4);
      offline = true;

      expect((await LessonService().list(level: 'N4')).items.single.id, 'b1');
      expect((await LessonService().detail('b1')).lesson.title, 'Đi tàu');
      final words = VocabularyService();
      expect((await words.getVocabularies(level: 'N4', page: 2)).page, 2);
      expect((await words.getVocabularies()).page, 1);
      expect((await words.getSets('N4')).single.id, 'N4.trip.1');
      expect((await words.getSet('N4.trip.1')).words.single.word, '旅');
      expect((await KanjiService().list()).items, isNotEmpty);
      expect((await KanjiService().list(level: 'N4', page: 2)).page, 2);
      expect((await GrammarService().list(level: 'N4')).items, isNotEmpty);

      // Chi tiết chưa từng mở: lấy lại từ danh sách đã tải.
      expect((await GrammarService().detail('g1')).pattern, '〜ながら');
      expect((await KanjiService().detail('k1')).character, '旅');
      expect((await words.getVocabularyById('v1')).meaning, 'chuyến đi');
      await expectLater(KanjiService().detail('khong-co'), throwsA(isA<ServerException>()));

      await expectLater(ApiClient().preloadOfflineContent(), throwsA(isA<ServerException>()));
    }, () => server(offline: () => offline));
  });

  test('không tải nhóm không chọn và không tải trùng', () async {
    final requests = <String>[];
    await http.runWithClient(() async {
      await ApiClient().preloadOfflineContent(level: 'N4', lessons: false, vocabulary: false, kanji: false);
    }, () => server(offline: () => false, requests: requests));
    expect(requests, everyElement(startsWith('/grammar?')));
    expect(requests.toSet(), hasLength(requests.length));
  });

  test('cập nhật bản đã tải: mục bị gỡ thì bỏ, mục khác vẫn làm mới', () async {
    for (final id in ['1', '2', '3']) {
      await OfflineCache().write('/news/$id', {'data': 'cũ'});
    }
    await http.runWithClient(() async {
      expect(await ApiClient().syncOfflineCache(), 1);
    },
        () => MockClient((request) async => switch (request.url.path.split('/').last) {
              '1' => http.Response('{}', 403),
              '2' => http.Response('{}', 404),
              _ => http.Response('{"data":"moi"}', 200),
            }));
    expect(await OfflineCache().keys(), ['/news/3']);
    expect(await OfflineCache().read('/news/3'), {'data': 'moi'});
  });

  for (final status in [401, 403, 404]) {
    test('HTTP $status không trả lại nội dung đã lưu', () async {
      await OfflineCache().write('/lesson/1', {'data': 'old'});
      await ApiClient().setOfflineModeEnabled(true);
      await http.runWithClient(() async {
        await expectLater(ApiClient().get('/lesson/1', cache: true),
            throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', status)));
      }, () => MockClient((_) async => http.Response('{}', status)));
      if (status != 401) expect(await OfflineCache().read('/lesson/1'), isNull);
    });
  }
}
