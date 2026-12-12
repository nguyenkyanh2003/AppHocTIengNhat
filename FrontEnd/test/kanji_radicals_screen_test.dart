import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_radical.dart';
import 'package:apphoctiengnnhat/features/kanji/providers/kanji_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_list_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';

class _FakeService extends KanjiService {
  @override
  Future<Paged<Kanji>> list({int page = 1, int limit = KanjiService.pageSize, String? level, int? radical}) async {
    final items = radical == 85
        ? [Kanji.fromJson({'_id': 'k1', 'character': '海', 'hanviet': 'Hải', 'meaning': 'biển', 'level': 'N4'})]
        : [Kanji.fromJson({'_id': 'k2', 'character': '漁', 'hanviet': 'Ngư', 'meaning_en': 'fishing', 'level': 'N1'})];
    return Paged(items: items, page: 1, limit: limit, total: items.length, totalPages: 1);
  }

  @override
  Future<List<Kanji>> search(String keyword, {String? level}) async =>
      [Kanji.fromJson({'_id': 'k2', 'character': '漁', 'hanviet': 'Ngư', 'meaning_en': 'fishing', 'level': 'N1'})];

  @override
  Future<List<KanjiRadical>> radicals({String? level}) async => const [
        KanjiRadical(number: 85, character: '水', name: 'Thuỷ', meaning: 'nước', variant: '氵', count: 5),
        KanjiRadical(number: 75, character: '木', name: 'Mộc', meaning: 'cây gỗ', count: 3),
      ];
}

Widget _app() => ChangeNotifierProvider(
      create: (_) => KanjiProvider(service: _FakeService()),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('vi', 'VN')],
        locale: const Locale('vi', 'VN'),
        home: const KanjiListScreen(),
      ),
    );

void main() {
  testWidgets('mở màn là danh sách chữ; Theo bộ thủ: lưới bộ → chữ của một bộ kèm mẹo nhớ → đóng về lưới',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('漁'), findsOneWidget, reason: 'người mở màn Kanji muốn thấy chữ trước');
    expect(find.text('Thuỷ'), findsNothing);

    await tester.tap(find.text('Theo bộ thủ'));
    await tester.pumpAndSettle();
    expect(find.text('Thuỷ'), findsOneWidget);
    expect(find.text('5 chữ'), findsOneWidget);
    expect(find.text('氵'), findsOneWidget, reason: 'bộ hiện dạng biến thể hay gặp trong chữ');

    await tester.tap(find.text('Thuỷ'));
    await tester.pumpAndSettle();
    expect(find.text('Bộ Thuỷ · 水 (氵)'), findsOneWidget);
    expect(find.text('Chữ có bộ này thường liên quan tới “nước”.'), findsOneWidget);
    expect(find.text('biển'), findsOneWidget);

    await tester.tap(find.byTooltip('Về danh sách bộ thủ'));
    await tester.pumpAndSettle();
    expect(find.text('Mộc'), findsOneWidget);
  });

  testWidgets('tìm kiếm ra thẳng danh sách chữ; chữ chưa có nghĩa tiếng Việt ghi rõ (EN)', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'fish');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('fishing (EN)'), findsOneWidget);
  });
}
