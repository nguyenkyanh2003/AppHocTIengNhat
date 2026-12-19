import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/shared/widgets/search_field.dart';

void main() {
  late List<String> sent;

  Widget field({String initial = ''}) => MaterialApp(
        home: Scaffold(body: SearchField(hint: 'Tìm...', initial: initial, onSearch: sent.add)),
      );

  setUp(() => sent = []);

  testWidgets('gõ liền tay chỉ gửi một lần khi ngừng gõ; Enter gửi ngay', (tester) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), 'sa');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'sakura ');
    expect(sent, isEmpty);
    await tester.pump(SearchField.debounce);
    expect(sent, ['sakura']);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(sent, ['sakura'], reason: 'cùng từ khoá thì không gửi lại');

    await tester.enterText(find.byType(TextField), 'hana');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(sent, ['sakura', 'hana']);
    await tester.pump(SearchField.debounce);
    expect(sent, hasLength(2));
  });

  testWidgets('mở lại màn còn từ khoá cũ thì ô hiện từ khoá đó, xoá được', (tester) async {
    await tester.pumpWidget(field(initial: 'mizu'));
    expect(find.text('mizu'), findsOneWidget);

    await tester.tap(find.byTooltip('Xoá tìm kiếm'));
    await tester.pump();
    expect(sent, ['']);
    expect(find.byTooltip('Xoá tìm kiếm'), findsNothing);
  });
}
