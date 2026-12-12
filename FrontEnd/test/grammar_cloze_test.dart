import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/grammar/models/grammar.dart';
import 'package:apphoctiengnnhat/features/grammar/models/grammar_cloze.dart';
import 'package:apphoctiengnnhat/features/grammar/providers/grammar_practice_provider.dart';
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_practice_screen.dart';
import 'package:apphoctiengnnhat/features/grammar/services/grammar_service.dart';
import 'package:apphoctiengnnhat/features/grammar/widgets/grammar_cloze_view.dart';

Grammar _grammar(String id, String title, List<String> examples, {String pattern = ''}) => Grammar(
      id: id,
      title: title,
      pattern: pattern,
      meaning: 'Nghĩa $id',
      level: 'N5',
      examples: examples,
    );

final _set = [
  _grammar('ta', '〜たことがあります', ['日本へ行ったことがあります。\nTôi đã từng đến Nhật.']),
  _grammar('hou', '〜ほうがいいです', ['毎日運動したほうがいいです。\nNên vận động mỗi ngày.']),
  _grammar('nakereba', '〜なければなりません', ['薬を飲まなければなりません。\nPhải uống thuốc.']),
  _grammar('tewa', '〜てはいけません (cấm)', ['ここで写真を撮ってはいけません。\nKhông được chụp ảnh ở đây.']),
  _grammar('shimau', '〜てしまいます', ['宿題を忘れてしまいました。\nTôi lỡ quên bài tập.']),
  _grammar('miru', '〜てみます', ['日本の料理を作ってみました。\nTôi đã thử nấu món Nhật.']),
  _grammar('dekiru', 'ことができる', ['日本語を話すことができます。\nTôi có thể nói tiếng Nhật.']),
  _grammar('none', 'Tôn kính ngữ (尊敬語)', ['先生がいらっしゃいました。']),
];

class _FakeService extends GrammarService {
  _FakeService(this.grammars);

  final List<Grammar> grammars;
  final calls = <String?>[];
  Object? failure;

  @override
  Future<Paged<Grammar>> list({
    int page = 1,
    int limit = GrammarService.pageSize,
    String? level,
    String? search,
    GrammarSort sort = GrammarSort.title,
  }) async {
    calls.add(level);
    if (failure != null) throw failure!;
    return Paged(items: grammars, page: page, limit: limit, total: grammars.length, totalPages: 1);
  }
}

void main() {
  group('dạng của mẫu', () {
    test('lấy cụm chữ Nhật trong tên; chú thích Latin trong ngoặc bị bỏ, ngoặc chữ Nhật thành chỗ ngắt', () {
      expect(grammarForms(_grammar('a', 'ました / ませんでした', [])), ['ました', 'ませんでした']);
      expect(grammarForms(_grammar('a', '〜ように (mục đích)', [])), ['ように']);
      expect(grammarForms(_grammar('a', 'Thể ý chí 〜（よ）うと思っています', [])), ['よ', 'うと思っています']);
      expect(grammarForms(_grammar('a', '〜が好きです / 上手です', [])), ['が好きです', '上手です']);
      // Tên không có chữ Nhật dùng được thì lấy từ cấu trúc.
      expect(grammarForms(_grammar('a', 'Thể thường', [], pattern: 'Vた + ことがある')), ['た', 'ことがある']);
    });

    test('gốc chia chỉ có ở dạng động từ', () {
      expect(grammarStem('てしまいます'), 'てしまい');
      expect(grammarStem('ことができる'), 'ことができ');
      expect(grammarStem('てもらう'), 'てもら');
      expect(grammarStem('そうです'), isNull);
      expect(grammarStem('のに'), isNull);
      expect(grammarStem('る'), isNull);
    });

    test('loại của dạng đoán từ đuôi: kết câu, vị ngữ, trợ từ nối', () {
      expect(grammarFormKind('そうです'), GrammarFormKind.copula);
      expect(grammarFormKind('でしょう'), GrammarFormKind.copula);
      expect(grammarFormKind('なければなりません'), GrammarFormKind.predicate);
      expect(grammarFormKind('ことができる'), GrammarFormKind.predicate);
      expect(grammarFormKind('から'), GrammarFormKind.connective);
      expect(grammarFormKind('ながら'), GrammarFormKind.connective);
      expect(grammarFormKind('と'), GrammarFormKind.connective);
      expect(grammarFormKind('まで'), GrammarFormKind.connective, reason: 'quá ngắn để là vị ngữ');
    });
  });

  group('dựng lượt điền', () {
    final questions = buildGrammarCloze(_set, random: Random(3), size: 100);

    test('chỗ trống ghép lại đúng câu gốc; nghĩa của câu đi kèm; mỗi mẫu một câu', () {
      expect(questions, isNotEmpty);
      for (final question in questions) {
        final source = question.grammar.examples.first.split('\n');
        expect(question.sentence, source.first);
        expect(question.translation, source.length > 1 ? source[1] : null);
        expect(question.choices.where((choice) => choice == question.answerText), hasLength(1));
        expect(question.choices.length, inInclusiveRange(3, 4));
      }
      expect(questions.map((question) => question.grammar.id).toSet(), hasLength(questions.length));
      expect(questions.map((question) => question.grammar.id), isNot(contains('none')));
    });

    test('câu chia khác dạng ghi ở tên mẫu thì che gốc, phương án sai cũng là gốc', () {
      final shimau = questions.singleWhere((question) => question.grammar.id == 'shimau');
      expect((shimau.before, shimau.answerText, shimau.after), ('宿題を忘れ', 'てしまい', 'ました。'));
      for (final choice in shimau.choices) {
        expect(choice.endsWith('ます') || choice.endsWith('る'), isFalse, reason: 'phương án "$choice" lộ đuôi');
      }

      final hou = questions.singleWhere((question) => question.grammar.id == 'hou');
      expect(hou.answerText, 'ほうがいいです');
      expect(hou.choices, isNot(contains('てしまい')));
    });

    test('phương án ghép thành một câu ví dụ có sẵn thì không dùng làm phương án sai', () {
      final twins = [
        _grammar('ga', 'が', ['水が欲しいです。']),
        _grammar('wa', 'は', ['水は欲しいです。', '私は学生です。']),
        _grammar('mo', 'も', ['私も学生です。']),
        _grammar('no', 'の', ['私の本です。']),
        _grammar('de', 'で', ['バスで行きます。']),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final ga = buildGrammarCloze(twins, random: Random(seed), size: 100)
            .where((question) => question.grammar.id == 'ga' && question.after == '欲しいです。');
        for (final question in ga) {
          expect(question.choices, isNot(contains('は')));
        }
      }
    });

    test('đủ dạng cùng loại thì phương án sai cùng loại với đáp án', () {
      // Chỗ trống cần trợ từ nối mà phương án là "なければなりません" thì loại được ngay.
      final mixed = [
        _grammar('kara', '〜から', ['雨だから行きません。\nVì mưa nên không đi.']),
        _grammar('node', '〜ので', ['寒いので窓を閉めます。\nVì lạnh nên đóng cửa sổ.']),
        _grammar('noni', '〜のに', ['勉強したのに忘れました。\nĐã học vậy mà vẫn quên.']),
        _grammar('temo', '〜ても', ['高くても買います。\nDù đắt vẫn mua.']),
        _grammar('nagara', '〜ながら', ['音楽を聞きながら走ります。\nVừa nghe nhạc vừa chạy.']),
        ..._set,
      ];
      const connectives = {'kara', 'node', 'noni', 'temo', 'nagara'};
      for (var seed = 0; seed < 20; seed++) {
        for (final question in buildGrammarCloze(mixed, random: Random(seed), size: 100)) {
          if (!connectives.contains(question.grammar.id)) continue;
          for (final choice in question.choices) {
            expect(grammarFormKind(choice), GrammarFormKind.connective, reason: '"$choice" khác loại với đáp án');
          }
        }
      }
    });

    test('lượt giới hạn số câu', () {
      expect(buildGrammarCloze(_set, random: Random(1), size: 2), hasLength(2));
    });
  });

  group('GrammarPracticeProvider', () {
    test('tải cả cấp độ, chấm ngay, liệt kê câu nhầm; lượt sau không tải lại', () async {
      final service = _FakeService(_set);
      final practice = GrammarPracticeProvider(service: service, random: Random(5));
      await practice.start('N5');

      expect(service.calls, ['N5']);
      final total = practice.total;
      expect(total, greaterThanOrEqualTo(grammarClozeMinimum));

      for (var i = 0; i < total; i++) {
        final question = practice.current!;
        practice.pick(i == 0 ? (question.answer + 1) % question.choices.length : question.answer);
        practice.pick(question.answer); // đã chọn thì không đổi được
        practice.next();
      }
      expect(practice.isFinished, isTrue);
      expect((practice.correctCount, practice.missed.length), (total - 1, 1));

      await practice.start('N5');
      expect(service.calls, ['N5']);
      expect((practice.index, practice.correctCount, practice.missed.length), (0, 0, 0));
    });

    test('quá ít câu dùng được thì là lượt rỗng; lỗi mạng là lỗi', () async {
      final few = GrammarPracticeProvider(service: _FakeService(_set.take(2).toList()));
      await few.start('N3');
      expect(few.questions.valueOrNull, isEmpty);

      final offline = GrammarPracticeProvider(service: _FakeService(_set)..failure = Exception('mất mạng'));
      await offline.start('N5');
      expect(offline.questions.errorOrNull, isNotNull);
    });
  });

  testWidgets('màn luyện: chọn sai thấy đáp án và mẫu, đi hết lượt thì xem kết quả', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = <String>[];
    await tester.pumpWidget(MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => GrammarPracticeScreen(level: 'N5', service: _FakeService(_set)),
        ),
        GoRoute(
          path: '/grammar/:id',
          builder: (context, state) {
            opened.add(state.pathParameters['id']!);
            return const Scaffold(body: Text('chi tiết'));
          },
        ),
      ]),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Chọn phần điền vào chỗ trống'), findsOneWidget);
    // Câu dịch thường dịch luôn phần bị che: chỉ hiện sau khi trả lời.
    final opening = tester.widget<GrammarClozeView>(find.byType(GrammarClozeView)).question;
    expect(find.text(opening.translation!), findsNothing);
    var first = true;
    String? firstMissed;
    while (find.text('Chọn phần điền vào chỗ trống').evaluate().isNotEmpty) {
      final question = tester.widget<GrammarClozeView>(find.byType(GrammarClozeView)).question;
      final choice = first ? (question.answer + 1) % question.choices.length : question.answer;
      await tester.tap(find.text(question.choices[choice]).last);
      await tester.pump();
      if (first) {
        expect(find.text(question.translation!), findsOneWidget);
        expect(find.text('Chưa đúng: cần điền「${question.answerText}」.'), findsOneWidget);
        expect(find.text(question.grammar.title), findsOneWidget);
        firstMissed = question.grammar.title;
        first = false;
      }
      final next = find.text('Câu tiếp').evaluate().isNotEmpty ? find.text('Câu tiếp') : find.text('Xem kết quả');
      await tester.tap(next);
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('câu đúng'), findsOneWidget);
    expect(find.text('Mẫu còn nhầm'), findsOneWidget);
    await tester.tap(find.text(firstMissed!).last);
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });
}
