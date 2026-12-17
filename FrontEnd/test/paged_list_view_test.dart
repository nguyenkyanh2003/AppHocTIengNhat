import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/shared/widgets/load_more_footer.dart';
import 'package:apphoctiengnnhat/shared/widgets/paged_list_view.dart';

final _items = List.generate(40, (index) => 'Mục $index');

Widget _host({required bool hasMore, required VoidCallback onLoadMore, List<String>? items, String? error}) => MaterialApp(
      home: Scaffold(
        body: PagedListView<String>(
          items: items ?? _items,
          hasMore: hasMore,
          isLoadingMore: false,
          loadMoreError: error,
          onLoadMore: onLoadMore,
          itemBuilder: (context, item) => SizedBox(height: 60, child: Text(item)),
        ),
      ),
    );

void main() {
  testWidgets('cuộn gần cuối thì xin trang sau, ô cuối hiện vòng xoay', (tester) async {
    var loads = 0;
    await tester.pumpWidget(_host(hasMore: true, onLoadMore: () => loads++));

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(loads, 0, reason: 'còn xa cuối danh sách');

    await tester.drag(find.byType(ListView), const Offset(0, -20000));
    await tester.pump(const Duration(seconds: 1));
    expect(loads, greaterThan(0));
    expect(find.byType(LoadMoreFooter), findsOneWidget);
  });

  testWidgets('danh sách ngắn hơn màn, không cuộn được, vẫn tải trang sau', (tester) async {
    var loads = 0;
    await tester.pumpWidget(_host(items: const ['Mục duy nhất'], hasMore: true, onLoadMore: () => loads++));
    await tester.pump();
    expect(loads, 1);

    // Đang có lỗi thì chờ người dùng bấm thử lại, không tự gọi dồn lên máy chủ.
    await tester.pumpWidget(
      _host(items: const ['Mục duy nhất'], hasMore: true, error: 'Mất mạng', onLoadMore: () => loads++),
    );
    await tester.pump();
    expect(loads, 1);
    await tester.tap(find.text('Thử lại'));
    expect(loads, 2);
  });

  testWidgets('hết trang thì không xin thêm và không có ô cuối', (tester) async {
    var loads = 0;
    await tester.pumpWidget(_host(hasMore: false, onLoadMore: () => loads++));

    await tester.drag(find.byType(ListView), const Offset(0, -20000));
    await tester.pumpAndSettle();

    expect(loads, 0);
    expect(find.byType(LoadMoreFooter), findsNothing);
    expect(find.text('Mục 39'), findsOneWidget);
  });
}
