import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/router/open_popups.dart';

void main() {
  testWidgets('địa chỉ đổi thì hộp thoại của trang cũ đóng lại như khi bấm Huỷ', (tester) async {
    final popups = OpenPopups();
    await tester.pumpWidget(MaterialApp(navigatorObservers: [popups.observer()], home: const Text('Trang')));
    final context = tester.element(find.text('Trang'));

    final answer = showDialog<bool>(context: context, builder: (_) => const AlertDialog(title: Text('Xoá?')));
    showModalBottomSheet<void>(context: context, builder: (_) => const Text('Tấm trượt'));
    await tester.pumpAndSettle();
    expect(find.text('Xoá?'), findsOneWidget);

    popups.closeAll();
    await tester.pumpAndSettle();

    expect(find.text('Xoá?'), findsNothing);
    expect(find.text('Tấm trượt'), findsNothing);
    expect(find.text('Trang'), findsOneWidget, reason: 'không đóng nhầm trang');
    expect(await answer, isNull);
  });

  testWidgets('tấm nằm dưới một trang khác được giữ lại để quay về', (tester) async {
    final popups = OpenPopups();
    await tester.pumpWidget(MaterialApp(navigatorObservers: [popups.observer()], home: const Text('Trang')));
    final context = tester.element(find.text('Trang'));

    showModalBottomSheet<void>(context: context, builder: (_) => const Text('Tra từ'));
    await tester.pumpAndSettle();
    final navigator = Navigator.of(context);
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Text('Chi tiết từ')));
    await tester.pumpAndSettle();

    popups.closeAll();
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết từ'), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Tra từ'), findsOneWidget);
  });
}
