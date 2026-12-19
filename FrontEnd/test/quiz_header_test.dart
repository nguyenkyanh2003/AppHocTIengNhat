import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_quiz.dart';

Widget _host(Widget child) => MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: child));

Widget _header({int total = 9, ValueChanged<int>? onJump}) => QuizHeader(
      title: 'Chào hỏi khi gặp nhau',
      index: 2,
      total: total,
      onClose: () {},
      verdicts: [true, false, for (var i = 2; i < total; i++) null],
      onJump: onJump,
    );

void main() {
  group('hàng ô câu ở đầu phiên', () {
    testWidgets('chạm ô nào mở câu đó, ô đủ cao cho ngón tay', (tester) async {
      tester.view.physicalSize = const Size(390, 664);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final jumps = <int>[];
      await tester.pumpWidget(_host(_header(onJump: jumps.add)));

      final fifth = find.bySemanticsLabel('Mở câu 5, chưa trả lời');
      expect(tester.getSize(fifth).height, greaterThanOrEqualTo(44));
      await tester.tap(fifth);
      await tester.tap(find.bySemanticsLabel('Mở câu 1, đúng'));
      await tester.tap(find.bySemanticsLabel('Mở câu 2, chưa đúng'));

      expect(jumps, [4, 0, 1]);
    });

    testWidgets('phiên không cho quay lại thì hàng ô chỉ để xem', (tester) async {
      await tester.pumpWidget(_host(_header()));
      expect(find.bySemanticsLabel(RegExp('^Mở câu')), findsNothing);
    });
  });

  group('lời giải hiện ra sau khi chấm', () {
    Widget quiz({required bool answered, required ScrollController controller}) => _host(ListView(
          controller: controller,
          children: [
            const SizedBox(height: 580, child: Text('Đề và bốn phương án')),
            if (answered) const QuizFeedback(correct: false, title: 'Chưa đúng', detail: 'Vì sao: 〜てから là "sau khi".'),
          ],
        ));

    testWidgets('nằm khuất dưới màn thì tự cuộn vào tầm nhìn', (tester) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(quiz(answered: false, controller: controller));
      await tester.pumpWidget(quiz(answered: true, controller: controller));
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
      expect(tester.getRect(find.byType(QuizFeedback)).bottom, lessThanOrEqualTo(600));
    });

    testWidgets('mở lại câu đã trả lời thì đứng ở đầu câu', (tester) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(quiz(answered: true, controller: controller));
      await tester.pumpAndSettle();

      expect(controller.offset, 0);
    });
  });
}
