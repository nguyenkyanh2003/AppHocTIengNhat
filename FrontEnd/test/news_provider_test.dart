import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/news/models/news.dart';
import 'package:apphoctiengnnhat/features/news/models/news_reading.dart';
import 'package:apphoctiengnnhat/features/news/providers/news_provider.dart';
import 'package:apphoctiengnnhat/features/news/services/news_service.dart';
import 'package:apphoctiengnnhat/features/vocabulary/services/vocabulary_service.dart';

News _news(String id) => News(
      id: id,
      title: 'Tin $id',
      description: '',
      contentHtml: '',
      views: 0,
      createdAt: DateTime(2026, 9, 1),
    );

class _FakeService implements NewsService {
  final listCalls = <({int page, String? level, String? search})>[];
  Object? relatedFailure;
  Completer<News>? pendingDetail;

  @override
  Future<Paged<News>> list({int page = 1, int limit = NewsService.pageSize, String? level, String? search}) async {
    listCalls.add((page: page, level: level, search: search));
    return Paged(items: [_news('p$page')], page: page, limit: limit, total: 2, totalPages: 2);
  }

  @override
  Future<News> detail(String id) => pendingDetail?.future ?? Future.value(_news(id));

  @override
  Future<List<News>> related(String id, {int limit = 5}) async {
    if (relatedFailure != null) throw relatedFailure!;
    return [_news('lien-quan')];
  }

  Object? readingFailure;
  final readingCalls = <String>[];

  @override
  Future<NewsReading> reading(String id) async {
    readingCalls.add(id);
    if (readingFailure != null) throw readingFailure!;
    return NewsReading.fromJson({
      'title': [
        {'text': '本', 'kanji': '本'},
      ],
      'blocks': [
        {
          'type': 'paragraph',
          'segments': [
            {'text': '勉強', 'word': '勉強'},
          ],
        },
      ],
      'words': {
        '勉強': {'id': 'v1', 'word': '勉強', 'reading': 'べんきょう', 'meanings': [], 'ruby': []},
      },
      'kanji': {
        '本': {'character': '本', 'hanviet': 'BẢN'},
      },
    });
  }
}

class _FakeVocabulary extends VocabularyService {
  final added = <String>[];
  bool fail = false;

  @override
  Future<void> markAsLearned(String vocabularyId) async {
    if (fail) throw ApiException('Cần đăng nhập');
    added.add(vocabularyId);
  }
}

void main() {
  late _FakeService service;
  late _FakeVocabulary vocabulary;
  late NewsProvider provider;

  setUp(() {
    service = _FakeService();
    vocabulary = _FakeVocabulary();
    provider = NewsProvider(service: service, vocabulary: vocabulary);
  });

  test('tải theo bộ lọc rồi tải thêm đúng bộ lọc đó; làm mới giữ bộ lọc', () async {
    await provider.load(level: 'N4', search: 'nhật');
    await provider.loadMore();
    await provider.refresh();

    expect(service.listCalls, [
      (page: 1, level: 'N4', search: 'nhật'),
      (page: 2, level: 'N4', search: 'nhật'),
      (page: 1, level: 'N4', search: 'nhật'),
    ]);
    expect(provider.newsList.map((news) => news.id), ['p1']);
  });

  test('chi tiết hiện ngay; tin liên quan tải hỏng thì khối đó ẩn, bài vẫn đọc được', () async {
    service.relatedFailure = ApiException('Mất mạng');

    await provider.loadDetail('n1');

    expect(provider.detailState.valueOrNull?.id, 'n1');
    expect(provider.related, isEmpty);
  });

  test('mở bài khác giữa chừng: bài cũ về muộn không đè bài mới', () async {
    final slow = Completer<News>();
    service.pendingDetail = slow;
    final first = provider.loadDetail('cu');
    service.pendingDetail = null;
    await provider.loadDetail('moi');
    slow.complete(_news('cu'));
    await first;

    expect(provider.detailState.valueOrNull?.id, 'moi');
    expect(provider.related.single.id, 'lien-quan');
  });

  test('đánh dấu yêu thích bật tắt và chỉ giữ trong phiên', () {
    provider.toggleBookmark('n1');
    expect(provider.isBookmarked('n1'), isTrue);
    provider.toggleBookmark('n1');
    expect(provider.isBookmarked('n1'), isFalse);
  });

  test('mở bài thì tải luôn bản đọc; bản đọc hỏng thì bài vẫn đọc, thử lại được', () async {
    service.readingFailure = ApiException('Mất mạng');
    await provider.loadDetail('n1');

    expect(provider.detailState.valueOrNull?.id, 'n1');
    expect(provider.readingState.errorOrNull, isNotNull);

    service.readingFailure = null;
    await provider.retryReading();
    expect(service.readingCalls, ['n1', 'n1']);
    final reading = provider.readingState.valueOrNull!;
    expect(reading.title.single.kanji?.hanviet, 'BẢN');
    expect(reading.hasText, isTrue);
  });

  test('bài không mở được thì không gọi bản đọc', () async {
    service.pendingDetail = Completer<News>()..completeError(ApiException('Không tìm thấy'));
    await provider.loadDetail('n1');

    expect(service.readingCalls, isEmpty);
    expect(provider.readingState.hasData, isFalse);
  });

  test('furigana bật sẵn, bấm là tắt', () {
    expect(provider.furigana, isTrue);
    provider.toggleFurigana();
    expect(provider.furigana, isFalse);
  });

  test('thêm từ vào lịch ôn: nhớ trong phiên, không gửi lại; hỏng thì báo false', () async {
    expect(await provider.addToReview('v1'), isTrue);
    expect(await provider.addToReview('v1'), isTrue);
    expect(vocabulary.added, ['v1']);
    expect(provider.isInReview('v1'), isTrue);

    vocabulary.fail = true;
    expect(await provider.addToReview('v2'), isFalse);
    expect(provider.isInReview('v2'), isFalse);
  });
}
