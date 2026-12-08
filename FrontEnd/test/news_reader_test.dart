import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/news/models/news_reading.dart';
import 'package:apphoctiengnnhat/features/news/services/news_service.dart';
import 'package:apphoctiengnnhat/features/news/widgets/news_reader_body.dart';
import 'package:apphoctiengnnhat/features/news/widgets/word_lookup_sheet.dart';
import 'package:apphoctiengnnhat/shared/widgets/async_view.dart';

/// Đúng hình dạng `GET /news/:id/reading` trả về.
const _json = {
  'title': [
    {'text': '日本語', 'word': '日本語'},
    {'text': 'の'},
  ],
  'blocks': [
    {
      'type': 'heading',
      'level': 2,
      'segments': [
        {'text': '始める', 'word': '始める'},
      ],
    },
    {
      'type': 'paragraph',
      'segments': [
        {'text': '簡', 'kanji': '簡'},
        {'text': '単です。'},
        // Trỏ tới mục không có trong bảng tra: thành chữ thường.
        {'text': '幽霊', 'word': '幽霊'},
      ],
    },
    {'type': 'image', 'src': '/uploads/news/b.jpg'},
    {'type': 'video', 'src': 'x.mp4'},
  ],
  'words': {
    '日本語': {
      'id': 'v1',
      'word': '日本語',
      'reading': 'にほんご',
      'hanviet': 'NHẬT BẢN NGỮ',
      'level': 'N5',
      'meanings': [
        {'id': 'v1', 'meaning': 'Tiếng Nhật'},
      ],
      'ruby': [
        {'base': '日本語', 'ruby': 'にほんご'},
      ],
    },
    '始める': {
      'id': 'v4',
      'word': '始める',
      'reading': 'はじめる',
      'hanviet': null,
      'level': 'N4',
      'meanings': [
        {'id': 'v4', 'meaning': 'Bắt đầu'},
        {'id': 'v5', 'meaning': 'Mở đầu'},
      ],
      'ruby': [
        {'base': '始', 'ruby': 'はじ'},
        {'base': 'める'},
      ],
    },
  },
  'kanji': {
    '簡': {'character': '簡', 'hanviet': 'GIẢN', 'meaning': 'Đơn giản'},
  },
};

final _reading = NewsReading.fromJson(jsonDecode(jsonEncode(_json)) as Map<String, dynamic>);

void main() {
  group('NewsReading', () {
    test('đoạn trỏ vào bảng tra; mục không có trong bảng là chữ thường; khối lạ bị bỏ', () {
      expect(_reading.title.first.word?.reading, 'にほんご');
      expect(_reading.blocks, hasLength(3));

      final heading = _reading.blocks[0] as ReadingTextBlock;
      expect((heading.isHeading, heading.headingLevel), (true, 2));
      final word = heading.segments.single.word!;
      expect(word.ruby.map((part) => (part.base, part.ruby)), [('始', 'はじ'), ('める', null)]);
      expect(word.meanings.map((meaning) => meaning.meaning), ['Bắt đầu', 'Mở đầu']);

      final paragraph = _reading.blocks[1] as ReadingTextBlock;
      expect(paragraph.segments[0].kanji?.hanviet, 'GIẢN');
      expect(paragraph.segments[2].isLookup, isFalse);

      final image = _reading.blocks[2] as ReadingImage;
      expect(image.url, allOf(startsWith('http'), endsWith('/uploads/news/b.jpg')));
      expect(_reading.hasText, isTrue);
    });

    test('từ thiếu ruby thì cả mặt chữ là một phần, không có furigana', () {
      final word = ReadingWord.fromJson({'id': 'v', 'word': 'テスト', 'reading': 'てすと'});
      expect((word.ruby.single.base, word.hasFurigana), ('テスト', false));
      expect(NewsReading.fromJson(const {}).hasText, isFalse);
    });

    test('service gọi đúng đường dẫn và bóc `data`', () async {
      SharedPreferences.setMockInitialValues({});
      late Uri url;
      final reading = await http.runWithClient(
        () => NewsService().reading('n1'),
        () => MockClient((request) async {
          url = request.url;
          return http.Response.bytes(utf8.encode(jsonEncode({'data': _json})), 200,
              headers: const {'content-type': 'application/json; charset=utf-8'});
        }),
      );
      expect(url.path, '/api/news/n1/reading');
      expect(reading.words.keys, containsAll(['日本語', '始める']));
    });
  });

  group('bản đọc', () {
    late List<String> added;
    late bool failAdd;
    late int furiganaToggles;

    setUp(() {
      added = [];
      failAdd = false;
      furiganaToggles = 0;
    });

    Future<void> pump(WidgetTester tester, ViewState<NewsReading> state) => tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => SingleChildScrollView(
                  child: NewsArticleBody(
                    html: '<p>本文</p>',
                    reading: state,
                    actions: ReaderActions(
                      furigana: true,
                      onToggleFurigana: () => furiganaToggles += 1,
                      onRetry: () async {},
                      onLookup: (segment) => showWordLookup(
                        context,
                        segment: segment,
                        inReview: false,
                        onAddToReview: (id) async {
                          if (failAdd) return false;
                          added.add(id);
                          return true;
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('chạm từ: tấm tra có cách đọc, các nghĩa và thêm được vào lịch ôn', (tester) async {
      await pump(tester, ViewState.data(_reading));

      expect(find.byType(Html), findsNothing);
      expect(find.textContaining('単です。', findRichText: true), findsOneWidget);

      await tester.tap(find.text('始める'));
      await tester.pumpAndSettle();
      expect(find.byType(WordLookupSheet), findsOneWidget);
      expect(find.text('はじめる'), findsOneWidget);
      expect(find.text('1. Bắt đầu'), findsOneWidget);
      expect(find.text('2. Mở đầu'), findsOneWidget);

      await tester.tap(find.text('Thêm vào ôn tập'));
      await tester.pumpAndSettle();
      expect(added, ['v4']);
      expect(find.text('Đã có trong lịch ôn'), findsOneWidget);
    });

    testWidgets('thêm hỏng thì báo lại và nút vẫn bấm được', (tester) async {
      failAdd = true;
      await pump(tester, ViewState.data(_reading));

      await tester.tap(find.text('始める'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm vào ôn tập'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Chưa thêm được'), findsOneWidget);
      expect(find.text('Thêm vào ôn tập'), findsOneWidget);
    });

    testWidgets('chạm chữ Hán đứng lẻ: âm Hán Việt và nghĩa của chữ', (tester) async {
      await pump(tester, ViewState.data(_reading));

      await tester.tap(find.text('簡'));
      await tester.pumpAndSettle();
      expect(find.text('GIẢN'), findsOneWidget);
      expect(find.text('Đơn giản'), findsOneWidget);
      expect(find.text('Thêm vào ôn tập'), findsNothing);
    });

    testWidgets('công tắc furigana gọi về màn', (tester) async {
      await pump(tester, ViewState.data(_reading));

      final toggle = tester.widget<FuriganaToggle>(find.byType(FuriganaToggle));
      expect(toggle.value, isTrue);
      await tester.tap(find.text('Furigana'));
      expect(furiganaToggles, 1);
    });

    testWidgets('bản đọc hỏng: báo gọn kèm thử lại, bài vẫn đọc bằng HTML', (tester) async {
      await pump(tester, const ViewState.failure('Mất mạng'));

      expect(find.byType(ErrorStateView), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.byType(Html), findsOneWidget);
    });

    testWidgets('đang tải hay bài không có chữ để tra: đọc bằng HTML', (tester) async {
      await pump(tester, const ViewState.loading());
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await pump(tester, ViewState.data(NewsReading.fromJson(const {})));
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(FuriganaToggle), findsNothing);
    });
  });
}
