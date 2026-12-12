import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';
import 'package:apphoctiengnnhat/features/vocabulary/providers/vocabulary_provider.dart';
import 'package:apphoctiengnnhat/features/vocabulary/screens/vocabulary_detail_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/services/vocabulary_service.dart';

final _word = Vocabulary.fromJson({
  '_id': 'v1',
  'word': '名前',
  'hiragana': 'なまえ',
  'meaning': 'Tên',
  'hanviet': 'DANH TIỀN',
  'level': 'N5',
  'isLearned': false,
  'examples': [
    {'sentence': 'お名前は何ですか。', 'meaning': 'Tên bạn là gì?'},
  ],
  'kanjiBreakdown': [
    {'character': '名', 'hanviet': 'DANH'},
    {'character': '前', 'hanviet': 'TIỀN'},
  ],
  'relatedWords': [
    {'_id': 'v2', 'word': '午前', 'hiragana': 'ごぜん', 'meaning': 'Buổi sáng'},
  ],
});

final _other = Vocabulary.fromJson({
  '_id': 'v2',
  'word': '午前',
  'hiragana': 'ごぜん',
  'meaning': 'Buổi sáng',
  'level': 'N5',
  'isLearned': false,
});

class _FakeService extends VocabularyService {
  final List<String> marked = [];

  @override
  Future<Vocabulary> getVocabularyById(String id) async {
    final word = id == 'v2' ? _other : _word;
    return marked.contains(id) ? word.copyWith(isLearned: true, reviewBox: 1) : word;
  }

  @override
  Future<void> markAsLearned(String vocabularyId) async =>
      marked.add(vocabularyId);
}

late GoRouter _router;

Future<_FakeService> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = _FakeService();
  final router = _router = GoRouter(
    initialLocation: '/vocabulary/v1',
    routes: [
      GoRoute(
        path: '/vocabulary/:id',
        builder: (context, state) =>
            VocabularyDetailScreen(vocabularyId: state.pathParameters['id']!),
      ),
    ],
  );

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => VocabularyProvider(service: service),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

void main() {
  testWidgets('tiêu đề không lặp mặt chữ, có đủ các khối nội dung',
      (tester) async {
    await _pump(tester, const Size(1400, 1200));

    expect(find.text('Chi tiết từ vựng'), findsOneWidget);
    expect(find.text('名前'), findsOneWidget);
    expect(find.byTooltip('Nghe phát âm'), findsOneWidget);
    expect(find.text('Phân tích chữ Hán'), findsOneWidget);
    expect(find.text('DANH'), findsOneWidget);
    expect(find.text('お名前は何ですか。'), findsOneWidget);
    expect(find.text('午前'), findsOneWidget);
    // Nút trạng thái nằm trong thẻ, không còn nút nổi ở góc.
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('nút loa tự mang nhãn, không để nhãn dồn lên khối chữ bao ngoài', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, const Size(1400, 1200));

    // Tooltip bọc ngoài một nút thì nhãn gắn vào nút cha: trình đọc màn hình
    // đọc "Nghe phát âm, N5, 名前…" cho cả khối và một nút không tên.
    expect(
      tester.getSemantics(find.byTooltip('Nghe phát âm')),
      containsSemantics(tooltip: 'Nghe phát âm', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('màn rộng chia hai cột, màn hẹp xếp một cột', (tester) async {
    await _pump(tester, const Size(1400, 1200));
    final heroWide = tester.getTopLeft(find.text('名前'));
    final kanjiWide = tester.getTopLeft(find.text('Phân tích chữ Hán'));
    expect(kanjiWide.dx, greaterThan(heroWide.dx));

    await _pump(tester, const Size(420, 2400));
    final heroNarrow = tester.getTopLeft(find.text('名前'));
    final kanjiNarrow = tester.getTopLeft(find.text('Phân tích chữ Hán'));
    expect(kanjiNarrow.dy, greaterThan(heroNarrow.dy));
  });

  testWidgets('bấm "Đánh dấu đã học" thì nút chính nhường chỗ cho dòng trạng thái',
      (tester) async {
    final service = await _pump(tester, const Size(1400, 1200));

    await tester.tap(find.text('Đánh dấu đã học'));
    await tester.pumpAndSettle();

    expect(service.marked, ['v1']);
    expect(find.text('Đã học · đang trong lịch ôn tập'), findsOneWidget);
    expect(find.text('Đánh dấu đã học'), findsNothing, reason: 'trạng thái không vẽ thành nút chính');
    expect(find.text('Bỏ đánh dấu đã học'), findsOneWidget);
    expect(find.text('Hộp 1/5'), findsOneWidget);
  });

  testWidgets('đổi sang từ khác ngay trên địa chỉ (web) thì tải từ mới, không giữ từ cũ',
      (tester) async {
    await _pump(tester, const Size(1400, 1200));
    expect(find.text('名前'), findsOneWidget);

    // Sửa URL trên trình duyệt: cùng route, chỉ khác tham số, nên màn được dùng lại.
    _router.go('/vocabulary/v2');
    await tester.pumpAndSettle();

    expect(find.text('名前'), findsNothing);
    expect(find.text('午前'), findsOneWidget);
  });
}
