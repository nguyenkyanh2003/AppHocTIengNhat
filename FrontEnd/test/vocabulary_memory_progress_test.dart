import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_progress.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';
import 'package:apphoctiengnnhat/features/vocabulary/widgets/detail/vocabulary_memory_progress.dart';

final _now = DateTime(2026, 12, 11, 9);

Vocabulary _word(DateTime nextReview) => Vocabulary(
      id: 'v1',
      word: '名前',
      hiragana: 'なまえ',
      meaning: 'tên',
      isLearned: true,
      reviewBox: 2,
      srsProgress: SrsProgress(
        id: 'p1',
        itemId: 'v1',
        itemType: SrsProgress.itemTypeVocabulary,
        box: 2,
        nextReview: nextReview,
        streak: 1,
      ),
    );

Future<List<String>> _pump(WidgetTester tester, DateTime nextReview) async {
  final opened = <String>[];
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.lightTheme,
    routerConfig: GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: SingleChildScrollView(child: VocabularyMemoryProgress(vocabulary: _word(nextReview), now: _now)),
        ),
      ),
      GoRoute(
        path: '/srs',
        builder: (context, state) {
          opened.add('/srs');
          return const Scaffold(body: Text('phiên ôn'));
        },
      ),
    ]),
  ));
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  testWidgets('ngày ôn đã qua thì ghi quá hạn và mở thẳng phiên ôn', (tester) async {
    final opened = await _pump(tester, DateTime(2026, 9, 23, 8));

    expect(find.textContaining('Lần ôn tới'), findsNothing, reason: 'không hẹn một ngày đã qua');
    expect(find.text('Quá hạn ôn từ 23/09'), findsOneWidget);

    await tester.tap(find.text('Ôn ngay'));
    await tester.pumpAndSettle();
    expect(opened, ['/srs']);
  });

  testWidgets('đến hạn trong hôm nay thì ghi "hôm nay", chưa đến hạn thì ghi ngày ôn tới', (tester) async {
    await _pump(tester, DateTime(2026, 12, 11, 7));
    expect(find.text('Đến hạn ôn hôm nay'), findsOneWidget);

    await _pump(tester, DateTime(2026, 12, 14, 7, 30));
    expect(find.text('Lần ôn tới: 14/12/2026 07:30'), findsOneWidget);
    expect(find.text('Ôn ngay'), findsNothing);
  });
}
