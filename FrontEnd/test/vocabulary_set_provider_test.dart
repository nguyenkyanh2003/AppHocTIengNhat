import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary_set.dart';
import 'package:apphoctiengnnhat/features/vocabulary/providers/vocabulary_set_provider.dart';
import 'package:apphoctiengnnhat/features/vocabulary/screens/vocabulary_set_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/services/vocabulary_service.dart';
import 'package:apphoctiengnnhat/features/vocabulary/widgets/vocabulary_sets_tab.dart';

VocabularySet _set(String id,
        {String level = 'N5', String? section, int learned = 0}) =>
    VocabularySet(
      id: id,
      level: level,
      title: 'Bộ $id',
      section: section,
      part: 1,
      partCount: 1,
      wordCount: 2,
      learnedCount: learned,
    );

Vocabulary _word(String id, {bool learned = false}) => Vocabulary(
      id: id,
      word: 'từ $id',
      hiragana: 'kana',
      meaning: 'nghĩa',
      isLearned: learned,
    );

/// Service giả; mỗi lần hỏi danh sách bộ trả về một [Completer] để test tự
/// quyết định phản hồi nào về trước.
class _FakeService extends VocabularyService {
  final Map<String, Completer<List<VocabularySet>>> setRequests = {};
  VocabularySetDetail? detail;
  final List<String> marked = [];
  final List<String> unmarked = [];
  Object? markError;

  @override
  Future<List<VocabularySet>> getSets(String level) =>
      (setRequests[level] = Completer<List<VocabularySet>>()).future;

  @override
  Future<VocabularySetDetail> getSet(String setId) async => detail!;

  @override
  Future<void> markAsLearned(String vocabularyId) async {
    if (markError != null) throw markError!;
    marked.add(vocabularyId);
  }

  @override
  Future<void> unmarkAsLearned(String vocabularyId) async {
    unmarked.add(vocabularyId);
  }
}

/// Service giả trả đúng bộ theo mã, để thấy màn có tải lại bộ mới hay không.
class _SetsById extends VocabularyService {
  _SetsById(this.sets);

  final Map<String, VocabularySetDetail> sets;

  @override
  Future<VocabularySetDetail> getSet(String setId) async => sets[setId]!;
}

void main() {
  group('model', () {
    test('đọc JSON của backend và tính tiêu đề, tiến độ', () {
      final set = VocabularySet.fromJson({
        'id': 'N5.food.2',
        'level': 'N5',
        'title': 'Ăn uống',
        'section': null,
        'part': 2,
        'partCount': 4,
        'wordCount': 20,
        'learnedCount': 5,
      });

      expect(set.displayTitle, 'Ăn uống · Phần 2/4');
      expect(set.progress, 0.25);
      expect(set.isCompleted, isFalse);
    });

    test('bộ chỉ một phần không ghi "Phần 1/1"', () {
      expect(_set('N5.time.1').displayTitle, 'Bộ N5.time.1');
    });
  });

  group('provider', () {
    test('đổi tài khoản giữa lúc đánh dấu thì dừng bộ cũ và dùng cấp của người mới', () async {
      final service = _FakeService()
        ..detail = VocabularySetDetail(set: _set('N3.a'), words: [_word('a'), _word('b')]);
      final provider = VocabularySetProvider(service: service)..useDefaultLevel('N3');
      await provider.loadSet('N3.a');
      final pending = provider.markCurrentSetLearned();
      provider.clear();
      provider.useDefaultLevel('N2');
      expect(await pending, 0);
      expect(service.marked, ['a']);
      expect(provider.detailState.hasData, isFalse);
      expect(provider.level, 'N2');
      expect(provider.isMarking, isFalse);
    });

    test('lấy cấp mặc định theo trình độ, chỉ khi chưa tải lần nào', () async {
      final service = _FakeService();
      final provider = VocabularySetProvider(service: service)
        ..useDefaultLevel('N3');
      expect(provider.level, 'N3');

      final loading = provider.loadSets();
      service.setRequests['N3']!.complete([]);
      await loading;

      provider.useDefaultLevel('N1');
      expect(provider.level, 'N3');
    });

    test('phản hồi của cấp cũ về muộn không đè cấp mới', () async {
      final service = _FakeService();
      final provider = VocabularySetProvider(service: service);

      final first = provider.selectLevel('N4');
      final second = provider.selectLevel('N2');
      service.setRequests['N2']!.complete([_set('N2.1.n.1', level: 'N2')]);
      service.setRequests['N4']!.complete([_set('N4.work.1', level: 'N4')]);
      await Future.wait([first, second]);

      expect(provider.level, 'N2');
      expect(provider.setsState.valueOrNull!.single.id, 'N2.1.n.1');
    });

    test('đánh dấu cả bộ chỉ gửi những từ chưa học', () async {
      final service = _FakeService()
        ..detail = VocabularySetDetail(
          set: _set('N5.food.1'),
          words: [_word('a', learned: true), _word('b'), _word('c')],
        );
      final provider = VocabularySetProvider(service: service);
      await provider.loadSet('N5.food.1');

      final count = await provider.markCurrentSetLearned();

      expect(count, 2);
      expect(service.marked, ['b', 'c']);
      expect(provider.isMarking, isFalse);
    });

    test('bỏ đánh dấu cả bộ chỉ gửi những từ đã học', () async {
      final service = _FakeService()
        ..detail = VocabularySetDetail(
          set: _set('N5.food.1', learned: 2),
          words: [
            _word('a', learned: true),
            _word('b'),
            _word('c', learned: true)
          ],
        );
      final provider = VocabularySetProvider(service: service);
      await provider.loadSet('N5.food.1');

      expect(await provider.unmarkCurrentSetLearned(), 2);
      expect(service.unmarked, ['a', 'c']);
      expect(service.marked, isEmpty);
    });

    test('đổi trạng thái một từ gửi đúng lệnh theo trạng thái hiện tại',
        () async {
      final learned = _word('a', learned: true);
      final fresh = _word('b');
      final service = _FakeService()
        ..detail = VocabularySetDetail(
          set: _set('N5.food.1', learned: 1),
          words: [learned, fresh],
        );
      final provider = VocabularySetProvider(service: service);
      await provider.loadSet('N5.food.1');

      await provider.toggleWordLearned(learned);
      await provider.toggleWordLearned(fresh);

      expect(service.unmarked, ['a']);
      expect(service.marked, ['b']);
    });

    test('lỗi giữa chừng được ném ra và cờ đang đánh dấu được tắt', () async {
      final service = _FakeService()
        ..detail = VocabularySetDetail(set: _set('N5.food.1'), words: [
          _word('a'),
        ])
        ..markError = NetworkException('mất mạng');
      final provider = VocabularySetProvider(service: service);
      await provider.loadSet('N5.food.1');

      await expectLater(provider.markCurrentSetLearned(), throwsA(anything));
      expect(provider.isMarking, isFalse);
    });
  });

  testWidgets('đổi sang bộ khác ngay trên địa chỉ (web) thì tải bộ mới, không giữ bộ cũ',
      (tester) async {
    final service = _SetsById({
      'N5.food.1': VocabularySetDetail(set: _set('N5.food.1'), words: [_word('a')]),
      'N5.food.2': VocabularySetDetail(set: _set('N5.food.2'), words: [_word('b')]),
    });
    final router = GoRouter(
      initialLocation: '/vocabulary/sets/N5.food.1',
      routes: [
        GoRoute(
          path: '/vocabulary/sets/:setId',
          builder: (context, state) => VocabularySetScreen(setId: state.pathParameters['setId']!),
        ),
      ],
    );
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => VocabularySetProvider(service: service),
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(find.text('từ a'), findsOneWidget);

    // Sửa URL trên trình duyệt: cùng route, chỉ khác tham số, nên màn được dùng lại.
    router.go('/vocabulary/sets/N5.food.2');
    await tester.pumpAndSettle();

    expect(find.text('từ a'), findsNothing);
    expect(find.text('từ b'), findsOneWidget);
  });

  testWidgets('tên bộ đầy đủ nằm ở đầu thân màn, nút trên thẻ từ có chữ, chỉ một nút đánh dấu cả bộ',
      (tester) async {
    const long = VocabularySet(
      id: 'N5.family.2',
      level: 'N5',
      title: 'Gia đình và các mối quan hệ trong nhà',
      part: 2,
      partCount: 3,
      wordCount: 2,
      learnedCount: 0,
    );
    final service = _SetsById({
      'N5.family.2': VocabularySetDetail(set: long, words: [_word('a'), _word('b')]),
    });
    final router = GoRouter(
      initialLocation: '/vocabulary/sets/N5.family.2',
      routes: [
        GoRoute(
          path: '/vocabulary/sets/:setId',
          builder: (context, state) => VocabularySetScreen(setId: state.pathParameters['setId']!),
        ),
      ],
    );
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => VocabularySetProvider(service: service),
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Bộ từ vựng')), findsOneWidget);
    expect(find.text('Gia đình và các mối quan hệ trong nhà · Phần 2/3'), findsOneWidget);
    expect(find.text('Đã học'), findsWidgets);
    expect(find.text('Thêm thẻ'), findsWidgets);
    expect(find.byTooltip('Thêm vào bộ thẻ của tôi'), findsWidgets);
    expect(find.text('Đánh dấu thuộc cả bộ'), findsOneWidget);
    expect(find.text('Bỏ đánh dấu cả bộ'), findsNothing, reason: 'chưa thuộc từ nào thì không có gì để bỏ');
  });

  testWidgets('tab bộ từ vựng hiện tiêu đề mức độ khó và thẻ bộ',
      (tester) async {
    final service = _FakeService();
    final provider = VocabularySetProvider(service: service)
      ..useDefaultLevel('N3');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: VocabularySetsTab())),
      ),
    );
    final loading = provider.loadSets();
    service.setRequests['N3']!.complete([
      _set('N3.1.n.1', level: 'N3', section: 'Cơ bản', learned: 2),
      _set('N3.2.n.1', level: 'N3', section: 'Trung bình'),
    ]);
    await loading;
    await tester.pumpAndSettle();

    expect(find.text('Cơ bản'), findsOneWidget);
    expect(find.text('Trung bình'), findsOneWidget);
    expect(find.text('2/2 từ đã học'), findsOneWidget);
    expect(find.text('2 bộ · đã học 2/4 từ'), findsOneWidget);
  });
}
