import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_radical.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_strokes.dart';
import 'package:apphoctiengnnhat/features/kanji/providers/kanji_mnemonic_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_mnemonic_service.dart';
import 'package:apphoctiengnnhat/features/kanji/widgets/kanji_mnemonic_card.dart';

const _kanji = Kanji(
  id: 'k1',
  character: '休',
  hanviet: 'HƯU',
  meaning: 'nghỉ ngơi',
  radical: KanjiRadical(number: 9, character: '人', name: 'Nhân', meaning: 'người', variant: '亻'),
);

class _FailingService extends KanjiMnemonicService {
  @override
  Future<void> save(String userKey, String kanjiId, String text) async => throw StateError('đầy bộ nhớ');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('lưu theo từng tài khoản; chuỗi rỗng là xoá; quá dài thì cắt', () async {
    final service = KanjiMnemonicService();
    await service.save('an', 'k1', '  người tựa cây  ');
    await service.save('binh', 'k1', 'mẹo của Bình');

    expect(await service.load('an', 'k1'), 'người tựa cây');
    expect(await service.load('binh', 'k1'), 'mẹo của Bình');
    expect(await service.load('an', 'k2'), isNull);

    await service.save('an', 'k1', '   ');
    expect(await service.load('an', 'k1'), isNull);

    await service.save('an', 'k1', 'a' * 400);
    expect(await service.load('an', 'k1'), hasLength(KanjiMnemonicService.maxLength));
  });

  test('provider: chưa viết là chuỗi rỗng; lưu hỏng thì báo và giữ mẹo cũ', () async {
    final provider = KanjiMnemonicProvider();
    await provider.load(userKey: 'an', kanjiId: 'k1');
    expect(provider.note.valueOrNull, '');
    expect(await provider.save('người tựa cây'), isNull);
    expect(provider.note.valueOrNull, 'người tựa cây');

    final failing = KanjiMnemonicProvider(service: _FailingService());
    await failing.load(userKey: 'an', kanjiId: 'k1');
    expect(await failing.save('mới'), isNotNull);
    expect(failing.note.valueOrNull, 'người tựa cây');
  });

  testWidgets('thẻ mẹo: gợi ý từ bộ thủ, viết mẹo qua hộp thoại rồi hiện ngay', (tester) async {
    final provider = KanjiMnemonicProvider();
    await tester.runAsync(() => provider.load(userKey: 'an', kanjiId: 'k1'));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: ChangeNotifierProvider.value(
          value: provider,
          child: Builder(
            builder: (context) => KanjiMnemonicCard(
              kanji: _kanji,
              note: context.watch<KanjiMnemonicProvider>().note,
              onSave: provider.save,
            ),
          ),
        ),
      ),
    ));

    expect(find.textContaining('bộ Nhân 亻 — “người”'), findsOneWidget);
    expect(find.textContaining('“nghỉ ngơi”'), findsOneWidget);

    await tester.tap(find.text('Viết mẹo của bạn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Người tựa vào cây để nghỉ.');
    await tester.runAsync(() async {
      await tester.tap(find.text('Lưu'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.text('Người tựa vào cây để nghỉ.'), findsOneWidget);
    expect(find.text('Sửa mẹo'), findsOneWidget);
    expect(await tester.runAsync(() => KanjiMnemonicService().load('an', 'k1')), 'Người tựa vào cây để nghỉ.');
  });

  test('thành phần đọc từ data-parts; chữ đơn hoặc dữ liệu cũ thì không có', () {
    expect(KanjiStrokes.partsOf('<svg data-radical="宀" data-parts="宀 豕"><path d="M1,1"/></svg>'), ['宀', '豕']);
    expect(KanjiStrokes.partsOf('<svg data-radical="宀"><path d="M1,1"/></svg>'), isEmpty);
    expect(KanjiStrokes.partsOf('<svg data-parts="一"></svg>'), isEmpty);
    expect(KanjiStrokes.partsOf(null), isEmpty);
  });

  testWidgets('có thành phần thì vẽ phép cộng hình 宀 + 豕 = 家, bộ thủ được gọi tên', (tester) async {
    const ie = Kanji(
      id: 'k2',
      character: '家',
      hanviet: 'GIA',
      meaning: 'nhà',
      radical: KanjiRadical(number: 40, character: '宀', name: 'Miên', meaning: 'mái nhà'),
      strokeOrderSvg: '<svg data-radical="宀" data-parts="宀 豕"><path d="M1,1L2,2"/></svg>',
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: KanjiMnemonicCard(kanji: ie, note: const ViewState.data(''), onSave: (_) async => null),
      ),
    ));

    expect(find.bySemanticsLabel('Chữ 家 ghép từ 宀 và 豕'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.text('='), findsOneWidget);
    expect(find.text('bộ Miên'), findsOneWidget);
    expect(find.textContaining('ghép từ 宀 và 豕'), findsOneWidget);
    expect(find.textContaining('“nhà”'), findsOneWidget);
  });

  testWidgets('chữ tự nó là bộ thủ thì không vẽ 木 → 木, chưa có bộ thì ẩn gợi ý', (tester) async {
    Future<void> show(Kanji kanji) => tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: KanjiMnemonicCard(kanji: kanji, note: const ViewState.data(''), onSave: (_) async => null),
          ),
        ));

    await show(const Kanji(
      id: 'k3',
      character: '木',
      hanviet: 'MỘC',
      meaning: 'cây',
      radical: KanjiRadical(number: 75, character: '木', name: 'Mộc', meaning: 'cây'),
    ));
    expect(find.bySemanticsLabel(RegExp('^Chữ 木 có bộ')), findsNothing);
    expect(find.textContaining('Thử nối'), findsNothing);
    expect(find.textContaining('tự nó là bộ Mộc'), findsOneWidget);
    expect(find.bySemanticsLabel('Cấu tạo và mẹo nhớ'), findsOneWidget);

    await show(const Kanji(id: 'k4', character: '一', hanviet: 'NHẤT', meaning: 'một'));
    expect(find.bySemanticsLabel('Mẹo nhớ'), findsOneWidget);
    expect(find.textContaining('Nhìn hình chữ'), findsNothing);
    expect(find.textContaining('một cảnh ngắn'), findsNothing);
    expect(find.text('Viết mẹo của bạn'), findsOneWidget);
  });
}
