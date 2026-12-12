import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apphoctiengnnhat/features/home/services/home_service.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(jsonEncode(body), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

Map<String, Object?> _lesson(String id, int order) =>
    {'_id': id, 'title': 'Bài $order', 'level': 'N4', 'order': order};

void main() {
  test('một lời gọi cho cả bài tiếp theo lẫn từ mới hôm nay, gửi đúng trình độ và số ngày', () async {
    final requests = <http.Request>[];
    final today = await http.runWithClient(
      () => HomeService().loadToday(fallbackLevel: 'N5', wordLevel: 'N5', today: DateTime(2026, 12, 12, 23, 30)),
      () => MockClient((request) async {
        requests.add(request);
        return _json({
          'data': {
            'lesson_level': 'N4',
            'lesson_progress': [
              {
                'lesson': {'_id': 'b1', 'level': 'N4'},
                'is_completed': true,
                'last_studied_at': '2026-12-11T10:00:00.000Z',
              },
            ],
            'lessons': [_lesson('b2', 2), _lesson('b1', 1), _lesson('b3', 3)],
            'word_of_day': {'_id': 'w1', 'word': '猫', 'hiragana': 'ねこ', 'meaning': 'con mèo'},
          },
        });
      }),
    );

    expect(requests, hasLength(1), reason: 'trước đây là bốn, năm request nối nhau');
    expect(requests.single.url.path, '/api/progress/home/today');
    expect(requests.single.url.queryParameters, {
      'level': 'N5',
      'word_level': 'N5',
      'day': '${dayNumber(DateTime(2026, 12, 12))}',
    });

    final next = today.nextLesson!;
    expect(next.level, 'N4', reason: 'theo trình độ của bài vừa học, server báo về');
    expect(next.lesson!.id, 'b2', reason: 'bài 1 xong thì tới bài 2 theo thứ tự');
    expect((next.completedInLevel, next.totalInLevel), (1, 3));
    expect(today.wordOfDay!.word, '猫');
  });

  test('trình độ chưa có bài và kho từ rỗng: không có bài, không có từ, không lỗi', () async {
    final today = await http.runWithClient(
      () => HomeService().loadToday(fallbackLevel: 'N1', wordLevel: 'N1', today: DateTime(2026, 12, 12)),
      () => MockClient((_) async => _json({
            'data': {'lesson_level': 'N1', 'lesson_progress': [], 'lessons': [], 'word_of_day': null},
          })),
    );

    expect(today.nextLesson, isNull);
    expect(today.wordOfDay, isNull);
  });
}
