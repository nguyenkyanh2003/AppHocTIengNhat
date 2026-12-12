import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_card.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_progress.dart';
import 'package:apphoctiengnnhat/features/srs/providers/srs_provider.dart';
import 'package:apphoctiengnnhat/features/srs/services/srs_service.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';

final _due = DateTime.utc(2026, 9, 19, 3);

SrsCard _card(String id, {bool unavailable = false, DateTime? nextReview}) => SrsCard(
      progress: SrsProgress(
        id: 'p-$id',
        itemId: id,
        itemType: SrsProgress.itemTypeVocabulary,
        box: 1,
        nextReview: nextReview ?? _due,
        streak: 0,
      ),
      item: unavailable
          ? null
          : SrsVocabularyItem(Vocabulary(id: id, word: 'w$id', hiragana: 'k$id', meaning: 'm$id')),
      unavailable: unavailable,
    );

SrsCard _kanjiCard(String id) => SrsCard(
      progress: SrsProgress(
        id: 'p-kanji-$id',
        itemId: id,
        itemType: SrsProgress.itemTypeKanji,
        box: 1,
        nextReview: _due,
        streak: 0,
      ),
      item: SrsKanjiItem(Kanji(id: id, character: '学')),
      unavailable: false,
    );

Map<String, dynamic> _progressJson(String id, DateTime nextReview) => {
      '_id': 'p-$id',
      'item_id': id,
      'item_type': 'Vocabulary',
      'box': 2,
      'streak': 1,
      'next_review': nextReview.toIso8601String(),
    };

/// Service giả: trả các đợt thẻ theo thứ tự, ghi lại mọi lời gọi. Lỗi của lượt
/// ôn kế tiếp đặt qua [reviewErrors].
class _FakeSrsService extends SrsService {
  _FakeSrsService({List<List<SrsCard>> batches = const []}) : _batches = [...batches];

  final List<List<SrsCard>> _batches;
  final List<List<String>> dueExclusions = [];
  final List<int> dueLimits = [];
  final List<String?> dueTypes = [];
  final List<String?> statsTypes = [];
  final List<String?> dueCountTypes = [];
  final List<(String, bool, DateTime)> reviews = [];
  final List<String> reviewTypes = [];
  final List<String> resets = [];
  final List<String> removals = [];
  final List<Object> reviewErrors = [];
  Object? dueError;
  int dueCount = 7;
  Object? dueCountError;
  Completer<void>? reviewGate;

  @override
  Future<SrsBatch> fetchDue({
    List<String> excludeCardIds = const [],
    int limit = SrsService.defaultLimit,
    String? itemType,
  }) async {
    dueExclusions.add([...excludeCardIds]);
    dueLimits.add(limit);
    dueTypes.add(itemType);
    if (dueError != null) throw dueError!;
    return SrsBatch(cards: _batches.isEmpty ? const [] : _batches.removeAt(0), limit: limit);
  }

  @override
  Future<int> fetchDueCount({String? itemType}) async {
    dueCountTypes.add(itemType);
    if (dueCountError != null) throw dueCountError!;
    return dueCount;
  }

  @override
  Future<SrsStats> fetchStats({String? itemType}) async {
    statsTypes.add(itemType);
    return SrsStats(totalCards: 3, dueCount: dueCount, byBox: const {1: 1, 2: 2, 3: 0, 4: 0, 5: 0});
  }

  @override
  Future<SrsProgress> review({
    required String itemId,
    required String itemType,
    required bool isCorrect,
    required DateTime expectedNextReview,
  }) async {
    reviews.add((itemId, isCorrect, expectedNextReview));
    reviewTypes.add(itemType);
    await reviewGate?.future;
    if (reviewErrors.isNotEmpty) throw reviewErrors.removeAt(0);
    return SrsProgress.fromJson(_progressJson(itemId, _due.add(const Duration(days: 3))));
  }

  @override
  Future<SrsProgress> reset({
    required String itemId,
    required String itemType,
    required DateTime expectedNextReview,
  }) async {
    resets.add(itemId);
    return SrsProgress.fromJson(_progressJson(itemId, _due.add(const Duration(days: 1))));
  }

  @override
  Future<bool> remove({required String itemId, required String itemType}) async {
    removals.add('$itemType:$itemId');
    return true;
  }
}

ApiException _conflict(String code, [Map<String, dynamic>? current]) => BadRequestException(
      'conflict',
      statusCode: 409,
      code: code,
      details: current == null ? null : {'current_progress': current},
    );

/// Mặc định tắt hoàn tác (chấm là gửi ngay) để các test lượt ôn đọc thẳng kết
/// quả; test hoàn tác truyền [undoWindow] riêng.
Future<(SrsProvider, _FakeSrsService)> _started(
  List<List<SrsCard>> batches, {
  Duration undoWindow = Duration.zero,
}) async {
  final service = _FakeSrsService(batches: batches);
  final provider = SrsProvider(service: service, undoWindow: undoWindow);
  await provider.startSession();
  return (provider, service);
}

void main() {
  test('a session loads the first batch and shows its first card face down', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);

    expect(provider.sessionState, isA<ViewData<List<SrsCard>>>());
    expect(provider.currentCard?.itemId, 'a');
    expect(provider.isRevealed, isFalse);
    expect(service.dueExclusions.single, isEmpty);
  });

  test('an empty first batch ends the session with the summary stats', () async {
    final (provider, _) = await _started([]);

    expect(provider.isFinished, isTrue);
    expect(provider.tally.isEmpty, isTrue);
    expect(provider.statsState.valueOrNull?.totalCards, 3);
    expect(provider.dueCount, 7);
  });

  test('the position counts every card due in the session, not just the batch of 20', () async {
    // 38 thẻ đến hạn mà ghi "Thẻ 1 / 20" thì hết 20 thẻ con số lại nhảy lên 38.
    final service = _FakeSrsService(batches: [
      [_card('a'), _card('b')],
      [_card('c')],
    ])..dueCount = 3;
    final provider = SrsProvider(service: service, undoWindow: Duration.zero);
    await provider.startSession();

    expect(provider.sessionTotal, 3);
    for (final _ in ['a', 'b']) {
      provider.reveal();
      await provider.answer(remembered: true);
    }
    expect(provider.currentCard?.itemId, 'c');
    expect(provider.sessionTotal, 3, reason: 'sang đợt hai tổng không đổi');
  });

  test('a filtered session totals the due cards of that type only', () async {
    final (provider, service) = await _started([
      [_card('a')],
      [_kanjiCard('k')],
    ]);
    expect(service.dueCountTypes.last, isNull);

    await provider.setTypeFilter(SrsProgress.itemTypeKanji);
    expect(service.dueCountTypes.last, SrsProgress.itemTypeKanji);
  });

  test('without a due count the total is the cards already known', () async {
    final service = _FakeSrsService(batches: [
      [_card('a'), _card('b')],
    ])..dueCountError = NetworkException('mất mạng');
    final provider = SrsProvider(service: service, undoWindow: Duration.zero);
    await provider.startSession();

    expect(provider.currentCard?.itemId, 'a', reason: 'không đọc được số đến hạn vẫn ôn được');
    expect(provider.sessionTotal, 2);
  });

  test('a failed batch load is a failure state that can be retried', () async {
    final service = _FakeSrsService(batches: [
      [_card('a')],
    ])..dueError = NetworkException('mất mạng');
    final provider = SrsProvider(service: service, undoWindow: Duration.zero);

    await provider.startSession();
    expect(provider.sessionState.errorOrNull, 'mất mạng');

    service.dueError = null;
    await provider.reloadBatch();
    expect(provider.currentCard?.itemId, 'a');
  });

  test('answering sends the server schedule, counts it, and moves to the next card', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);

    provider.reveal();
    await provider.answer(remembered: false);

    expect(service.reviews.single, ('a', false, _due));
    expect(provider.tally.forgotten, 1);
    expect(provider.currentCard?.itemId, 'b');
    expect(provider.isRevealed, isFalse);
    expect(provider.dueCount, 7, reason: 'badge được làm mới sau mỗi lượt');
  });

  test('a double tap while the answer is in flight sends only one review', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);
    service.reviewGate = Completer<void>();

    final first = provider.answer(remembered: true);
    final second = provider.answer(remembered: true);
    expect(provider.isBusy, isTrue);
    service.reviewGate!.complete();
    await Future.wait([first, second]);

    expect(service.reviews, hasLength(1));
    expect(provider.tally.remembered, 1);
  });

  test('a network error keeps the card and the queue, and retry resends it', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);
    service.reviewErrors.add(NetworkException('Không thể kết nối'));

    await provider.answer(remembered: true);
    expect(provider.currentCard?.itemId, 'a');
    expect(provider.actionError, 'Không thể kết nối');
    expect(provider.tally.answered, 0);

    await provider.retry();
    expect(service.reviews, hasLength(2));
    expect(provider.currentCard?.itemId, 'b');
    expect(provider.actionError, isNull);
  });

  test('a card that is no longer due moves on without counting as an answer', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);
    service.reviewErrors.add(_conflict('SRS_NOT_DUE', _progressJson('a', _due.add(const Duration(days: 3)))));

    await provider.answer(remembered: true);

    expect(provider.currentCard?.itemId, 'b');
    expect(provider.tally.answered, 0);
    expect(provider.consumeNotice(), isNotNull);
    expect(provider.consumeNotice(), isNull, reason: 'thông báo chỉ đọc được một lần');
  });

  test('a changed schedule reloads the card and asks to answer again', () async {
    final newDue = _due.add(const Duration(hours: 1));
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
    ]);
    service.reviewErrors.add(_conflict('SRS_PROGRESS_CHANGED', _progressJson('a', newDue)));
    provider.reveal();

    await provider.answer(remembered: true);
    expect(provider.currentCard?.itemId, 'a');
    expect(provider.currentCard?.progress.nextReview, newDue);
    expect(provider.isRevealed, isFalse);

    await provider.answer(remembered: true);
    expect(service.reviews.last.$3, newDue, reason: 'lần sau gửi lịch mới nhận được');
  });

  test('missing content turns the card unavailable instead of dropping it', () async {
    final (provider, service) = await _started([
      [_card('a')],
    ]);
    service.reviewErrors.add(_conflict('ITEM_UNAVAILABLE'));

    await provider.answer(remembered: true);

    expect(provider.currentCard?.unavailable, isTrue);
  });

  test('skipped and handled cards are excluded when the next batch is fetched', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
      [_card('c')],
    ]);

    await provider.skip();
    await provider.removeCurrent();

    expect(service.removals, ['Vocabulary:b']);
    expect(service.dueExclusions.last, ['p-a', 'p-b']);
    expect(provider.currentCard?.itemId, 'c');
    expect(provider.tally.skipped, 1);
    expect(provider.tally.removed, 1);
  });

  test('a word and a kanji with the same item id stay two separate cards', () async {
    final (provider, service) = await _started([
      [_card('trung'), _kanjiCard('trung')],
    ]);

    await provider.skip();

    expect(provider.currentCard?.progress.itemType, SrsProgress.itemTypeKanji);
    expect(provider.handledCount, 1);

    await provider.skip();

    expect(service.dueExclusions.last, ['p-trung', 'p-kanji-trung']);
    expect(provider.handledCount, 2);
  });

  test('when every remaining card was skipped the session ends even if cards are still due', () async {
    final (provider, service) = await _started([
      [_card('a')],
    ]);

    await provider.skip();

    expect(provider.isFinished, isTrue);
    expect(provider.dueCount, 7);
    expect(service.dueExclusions.last, ['p-a']);
  });

  test('reset counts separately and a new session forgets the exclusions', () async {
    final (provider, service) = await _started([
      [_card('a')],
      [],
      [_card('a')],
    ]);

    await provider.resetCurrent();
    expect(service.resets, ['a']);
    expect(provider.tally.reset, 1);

    await provider.startSession();
    expect(service.dueExclusions.last, isEmpty);
    expect(provider.tally.isEmpty, isTrue);
  });

  test('a session takes every card type unless a filter is chosen', () async {
    final (provider, service) = await _started([
      [_kanjiCard('k1'), _card('a')],
    ]);

    expect(provider.typeFilter, isNull);
    expect(service.dueTypes.single, isNull);
    expect(provider.currentCard?.progress.itemType, SrsProgress.itemTypeKanji);
  });

  test('choosing a filter starts a new session of that type only, summary stats included', () async {
    final (provider, service) = await _started([
      [_card('a'), _card('b')],
      [_kanjiCard('k1')],
      [],
    ]);
    await provider.skip();
    expect(provider.currentCard?.itemId, 'b');

    await provider.setTypeFilter(SrsProgress.itemTypeKanji);
    expect(service.dueTypes.last, 'Kanji');
    expect(service.dueExclusions.last, isEmpty, reason: 'phiên mới quên thẻ đã xử lý');
    expect(provider.tally.isEmpty, isTrue);
    expect(provider.currentCard?.itemId, 'k1');

    await provider.skip();
    expect(service.dueTypes.last, 'Kanji');
    expect(service.statsTypes.last, 'Kanji');
  });

  test('every action on a kanji card carries the card type', () async {
    final (provider, service) = await _started([
      [_kanjiCard('k1'), _kanjiCard('k2')],
    ]);

    await provider.answer(remembered: true);
    await provider.removeCurrent();

    expect(service.reviewTypes, ['Kanji']);
    expect(service.removals, ['Kanji:k2']);
  });

  test('the batch size shrinks to stay within the session limit', () async {
    final cards = List.generate(SrsProvider.sessionLimit - 5, (i) => _card('c$i'));
    final (provider, service) = await _started([cards, []]);

    for (var i = 0; i < cards.length; i++) {
      await provider.skip();
    }

    expect(service.dueLimits.last, 5);
  });

  group('hoàn tác có giới hạn', () {
    const window = Duration(milliseconds: 40);
    Future<void> waitPastWindow() => Future<void>.delayed(const Duration(milliseconds: 120));

    test('lượt chấm chờ: thẻ chuyển ngay, chưa gửi; hết giờ thì gửi đúng một lần', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: true);
      expect(provider.currentCard?.itemId, 'b');
      expect(provider.tally.remembered, 1);
      expect(service.reviews, isEmpty);
      expect((provider.canUndo, provider.pendingRemembered), (true, true));

      await waitPastWindow();
      expect(service.reviews.single, ('a', true, _due));
      expect(provider.canUndo, isFalse);
    });

    test('hoàn tác đưa thẻ về đầu hàng, đã lật, trừ lại số liệu, và không gửi gì', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: false);
      provider.undo();

      expect(provider.currentCard?.itemId, 'a');
      expect(provider.isRevealed, isTrue);
      expect(provider.tally.isEmpty, isTrue);
      await waitPastWindow();
      expect(service.reviews, isEmpty);

      await provider.answer(remembered: true);
      await provider.whenSaved();
      expect(service.reviews.single, ('a', true, _due), reason: 'chấm lại thì gửi lượt mới');
    });

    test('chỉ lượt vừa chấm hoàn tác được: chấm thẻ kế tiếp thì gửi lượt trước', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b'), _card('c')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: true);
      provider.reveal();
      await provider.answer(remembered: false);

      expect(service.reviews.map((review) => review.$1), ['a']);
      provider.undo();
      expect(provider.currentCard?.itemId, 'b');
      expect(provider.tally.remembered, 1);
      expect(provider.tally.forgotten, 0);
    });

    test('chưa lật thì không nhận lượt chấm', () async {
      final (provider, service) = await _started([
        [_card('a')],
      ], undoWindow: window);

      await provider.answer(remembered: true);

      expect(provider.currentCard?.itemId, 'a');
      expect(provider.canUndo, isFalse);
    });

    test('thẻ cuối phiên vẫn hoàn tác được; tóm tắt đọc số liệu sau khi lượt đó đã gửi', () async {
      final (provider, service) = await _started([
        [_card('a')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: true);
      expect(provider.isFinished, isTrue);
      expect(service.statsTypes, isEmpty, reason: 'số liệu đọc trước khi gửi sẽ còn đếm thẻ này');
      expect(provider.canUndo, isTrue);

      await provider.whenSaved();
      expect(service.reviews, hasLength(1));
      expect(service.statsTypes, hasLength(1));
      expect(provider.statsState.hasData, isTrue);
    });

    test('gửi lỗi thì thẻ quay lại đầu hàng kèm lỗi; thử lại là gửi ngay', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b')],
      ], undoWindow: window);
      service.reviewErrors.add(NetworkException('Không thể kết nối'));

      provider.reveal();
      await provider.answer(remembered: true);
      await provider.whenSaved();

      expect(provider.currentCard?.itemId, 'a');
      expect(provider.actionError, isNotNull);
      expect(provider.tally.answered, 0);

      await provider.retry();
      expect(service.reviews, hasLength(2));
      expect(provider.currentCard?.itemId, 'b');
      expect(provider.canUndo, isFalse);
    });

    test('bỏ qua, mở phiên mới hay đổi bộ lọc đều gửi lượt đang chờ trước', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b'), _card('c')],
        [_card('d')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: true);
      await provider.skip();
      expect(service.reviews.map((review) => review.$1), ['a']);

      provider.reveal();
      await provider.answer(remembered: false);
      await provider.startSession();
      expect(service.reviews.map((review) => review.$1), ['a', 'c']);
    });

    test('đăng xuất bỏ lượt đang chờ, không gửi gì', () async {
      final (provider, service) = await _started([
        [_card('a'), _card('b')],
      ], undoWindow: window);

      provider.reveal();
      await provider.answer(remembered: true);
      provider.clear();
      await waitPastWindow();

      expect(service.reviews, isEmpty);
      expect(provider.canUndo, isFalse);
    });
  });

  test('số liệu cuối phiên kèm dự báo ôn; server cũ không gửi thì dự báo rỗng', () {
    final stats = SrsStats.fromJson({
      'total_cards': 3,
      'due_count': 0,
      'by_box': {'1': 3},
      'forecast': {
        'next_24h': 2,
        'days': [
          {'date': '2026-09-20', 'count': 1},
          {'date': '2026-09-21', 'count': 4},
          {'date': 'hỏng', 'count': 9},
        ],
      },
    });

    expect(stats.forecast.next24h, 2);
    expect(stats.forecast.days, [(date: DateTime(2026, 9, 20), count: 1), (date: DateTime(2026, 9, 21), count: 4)]);
    expect(SrsStats.fromJson({'total_cards': 0}).forecast.isEmpty, isTrue);
  });
}
