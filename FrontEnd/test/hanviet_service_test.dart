import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:apphoctiengnnhat/features/hanviet/services/hanviet_service.dart';

http.Response _json(Object body) => http.Response(jsonEncode(body), 200,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  test('họ từ của một chữ: từ cùng gốc và bẫy thành model có kiểu', () async {
    final family = await http.runWithClient(
      () => HanvietService().family('k1'),
      () => MockClient((request) async {
        expect('${request.method} ${request.url.path}', 'GET /api/hanviet/kanji/k1');
        return _json({
          'data': {
            'kanji': {'id': 'k1', 'character': '強', 'hanviet': 'Cường', 'meaning': 'mạnh'},
            'words': [
              {'id': 'v1', 'word': '強調', 'reading': 'きょうちょう', 'hanviet': 'CƯỜNG ĐIỀU', 'meaning': 'Nhấn mạnh', 'level': 'N3'},
            ],
            'traps': [
              {
                'word': '勉強',
                'reading': 'べんきょう',
                'hanviet': 'MIỄN CƯỠNG',
                'literal': 'miễn cưỡng, không tự nguyện',
                'meaning': 'học, học tập',
                'level': 'N5',
              },
            ],
          },
        });
      }),
    );

    expect((family.character, family.hanviet, family.isEmpty), ('強', 'Cường', false));
    expect(family.words.single.hanviet, 'CƯỜNG ĐIỀU');
    expect(family.words.single.level, 'N3');
    expect(family.traps.single.literal, 'miễn cưỡng, không tự nguyện');
  });

  test('lượt luyện gửi cấp và số câu, đọc câu bẫy và đáp án', () async {
    final questions = await http.runWithClient(
      () => HanvietService().quiz(level: 'N4'),
      () => MockClient((request) async {
        expect(request.url.path, '/api/hanviet/quiz');
        expect(request.url.queryParameters, {'level': 'N4', 'count': '10'});
        return _json({
          'data': [
            {
              'id': 'trap:勉強',
              'word': '勉強',
              'reading': 'べんきょう',
              'hanviet': 'MIỄN CƯỠNG',
              'trap': true,
              'choices': ['Miễn cưỡng', 'Học, học tập', 'Bản đồ', 'Thư'],
              'answer': 1,
              'explanation': 'Bẫy Hán Việt',
            },
          ],
          'total': 1,
        });
      }),
    );

    final question = questions.single;
    expect(question.isTrap, isTrue);
    expect(question.choices[question.answer], 'Học, học tập');
    expect(question.vocabularyId, isNull, reason: 'câu bẫy không phải một từ trong kho');
  });

  test('đưa một từ vào lịch ôn đi qua đường "đã học" của từ vựng', () async {
    await http.runWithClient(
      () => HanvietService().addToReview('v1'),
      () => MockClient((request) async {
        expect('${request.method} ${request.url.path}', 'POST /api/vocabulary/v1/mark-learned');
        return _json({'data': {'_id': 'p1', 'item_id': 'v1', 'box': 1}});
      }),
    );
  });
}
