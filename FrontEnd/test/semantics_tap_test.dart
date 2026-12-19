import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/jlpt/widgets/jlpt_choices.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_controls.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_marks.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_quiz.dart';

/// `Semantics(excludeSemantics: true)` bỏ cả nút bấm bên trong (`InkWell`,
/// `GestureDetector`) khỏi cây trợ năng: TalkBack và VoiceOver đọc được nhãn
/// nhưng chạm đúp không làm gì. Vùng bấm đã gói như vậy phải tự khai báo
/// `onTap` trên chính `Semantics` ngoài cùng.
void main() {
  test('Semantics che nút bấm bên trong thì tự mang onTap', () {
    final semantics = RegExp(r'\bSemantics\(');
    final tappable = RegExp(r'\b(onTap|onPressed|onChanged|onLongPress):');
    final violations = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('excludeSemantics: true')) continue;
        var start = i;
        while (start > 0 && !semantics.hasMatch(lines[start])) {
          start--;
        }
        // Tham số của chính Semantics: tới dòng `child:` cùng thụt lề.
        final indent = RegExp(r'^\s*').stringMatch(lines[i])!;
        var end = i;
        while (end + 1 < lines.length && !lines[end].startsWith('${indent}child:')) {
          end++;
        }
        final header = lines.sublist(start, end).join('\n');
        if (RegExp(r'\bonTap:').hasMatch(header)) continue;
        final child = lines.skip(end).take(30).join('\n');
        if (tappable.hasMatch(child)) {
          violations.add('${file.path.replaceAll(r'\', '/')}:${start + 1}');
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('nút và đề mục là mục riêng, không gộp vào chữ đứng cạnh trong cùng thẻ', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    await tester.pumpWidget(host(ListView(children: [
      Column(children: [
        const SectionLabel('Bộ thẻ của tôi'),
        const Text('Gia đình'),
        CozyPrimaryButton(label: 'Bắt đầu học', onPressed: () => pressed++),
      ]),
    ])));

    final button = tester.getSemantics(find.bySemanticsLabel('Bắt đầu học'));
    expect(button.label, 'Bắt đầu học');
    expect(button, containsSemantics(isButton: true, hasTapAction: true));
    button.owner!.performAction(button.id, SemanticsAction.tap);
    expect(pressed, 1);
    expect(tester.getSemantics(find.bySemanticsLabel('Bộ thẻ của tôi')).label, 'Bộ thẻ của tôi');
    handle.dispose();
  });

  testWidgets('đáp án thi JLPT chạm đúp bằng trình đọc màn hình là chọn', (tester) async {
    final handle = tester.ensureSemantics();
    int? picked;
    await tester.pumpWidget(host(JlptChoices(choices: const ['あ', 'い'], selected: null, onSelect: (i) => picked = i)));

    final node = tester.getSemantics(find.bySemanticsLabel('い'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(picked, 1);

    await tester.pumpWidget(host(const JlptChoices(choices: ['あ', 'い'], selected: 0, onSelect: null)));
    final locked = tester.getSemantics(find.bySemanticsLabel('い')).getSemanticsData();
    expect(locked.hasAction(SemanticsAction.tap), isFalse, reason: 'bài đã chốt thì không còn thao tác chọn');
    handle.dispose();
  });

  testWidgets('phương án trắc nghiệm trong phiên học chọn được bằng trình đọc màn hình', (tester) async {
    final handle = tester.ensureSemantics();
    var tapped = false;
    await tester.pumpWidget(host(QuizChoice(
      label: 'ねこ',
      state: QuizChoiceState.open,
      onTap: () => tapped = true,
    )));

    final node = tester.getSemantics(find.bySemanticsLabel(RegExp('ねこ')));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(tapped, isTrue);
    handle.dispose();
  });
}
