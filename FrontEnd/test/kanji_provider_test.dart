import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji.dart';
import 'package:apphoctiengnnhat/features/kanji/models/kanji_radical.dart';
import 'package:apphoctiengnnhat/features/kanji/providers/kanji_provider.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';

class _FakeService extends KanjiService {
  final calls = <String>[];
  Object? failure;
  int totalPages = 1;

  @override
  Future<Paged<Kanji>> list({int page = 1, int limit = KanjiService.pageSize, String? level, int? radical}) async {
    calls.add('list $page ${level ?? '*'}${radical == null ? '' : ' bộ $radical'}');
    if (failure != null) throw failure!;
    return Paged(items: [Kanji(id: 'p$page', character: '字')], page: page, limit: limit, total: 2, totalPages: totalPages);
  }

  @override
  Future<List<KanjiRadical>> radicals({String? level}) async {
    calls.add('radicals ${level ?? '*'}');
    if (failure != null) throw failure!;
    return const [KanjiRadical(number: 85, character: '水', name: 'Thuỷ', meaning: 'nước', variant: '氵', count: 5)];
  }

  @override
  Future<List<Kanji>> search(String keyword, {String? level}) async {
    calls.add('search $keyword ${level ?? '*'}');
    if (failure != null) throw failure!;
    return const [Kanji(id: 's1', character: '学')];
  }
}

void main() {
  late _FakeService service;
  late KanjiProvider provider;

  setUp(() {
    service = _FakeService();
    provider = KanjiProvider(service: service);
  });

  const water = KanjiRadical(number: 85, character: '水', name: 'Thuỷ', meaning: 'nước', variant: '氵', count: 5);

  test('mở màn là danh sách chữ của cấp đang chọn; chuyển sang bộ thủ thì tải lưới', () async {
    await provider.loadKanjis();
    expect(provider.showsRadicalGrid, isFalse);
    expect(service.calls, ['list 1 *']);

    await provider.setByRadical(true);
    await provider.filterByLevel('N4');
    expect(provider.showsRadicalGrid, isTrue);
    expect(service.calls, ['list 1 *', 'radicals *', 'radicals N4']);
    expect(provider.radicals.valueOrNull?.single.name, 'Thuỷ');
    expect(provider.selectedLevel, 'N4');

    await provider.setByRadical(false);
    expect(service.calls.last, 'list 1 N4', reason: 'về danh sách chữ thì bỏ bộ, giữ cấp');
  });

  test('chọn bộ thì tải chữ của bộ; đổi cấp vẫn giữ bộ; đóng thì về lưới', () async {
    await provider.filterByLevel('N4');
    await provider.selectRadical(water);

    expect(provider.showsRadicalGrid, isFalse);
    expect(service.calls.last, 'list 1 N4 bộ 85');
    expect(provider.kanjis.valueOrNull?.single.id, 'p1');

    await provider.filterByLevel('N5');
    expect(service.calls.last, 'list 1 N5 bộ 85');

    await provider.selectRadical(null);
    expect(service.calls.last, 'radicals N5');
  });

  test('chữ của một bộ tải thêm khi cuộn', () async {
    service.totalPages = 2;
    await provider.selectRadical(water);

    await provider.loadMore();

    expect(provider.kanjis.valueOrNull?.map((kanji) => kanji.id), ['p1', 'p2']);
    expect(provider.hasMore, isFalse);
  });

  test('tìm trong cấp độ đang chọn, không có trang sau; xoá từ khoá thì về lưới bộ', () async {
    await provider.setByRadical(true);
    await provider.filterByLevel('N5');
    await provider.search('  学 ');

    expect(provider.showsRadicalGrid, isFalse);
    expect(service.calls.last, 'search 学 N5');
    expect((provider.searchQuery, provider.hasMore), ('学', false));
    expect(provider.kanjis.valueOrNull?.single.id, 's1');

    await provider.search('');
    expect(provider.showsRadicalGrid, isTrue);
    expect(service.calls.last, 'radicals N5');
  });

  test('lỗi API hiện thành ViewFailure đọc được', () async {
    service.failure = ApiException('Mất kết nối');

    await provider.loadKanjis();
    expect(provider.kanjis.errorOrNull, 'Mất kết nối');

    await provider.setByRadical(true);
    expect(provider.radicals.errorOrNull, 'Mất kết nối');

    await provider.selectRadical(water);
    expect(provider.kanjis.errorOrNull, 'Mất kết nối');
  });

  test('đăng xuất xoá sạch danh sách và bộ lọc', () async {
    await provider.setByRadical(true);
    await provider.filterByLevel('N3');
    await provider.search('学');

    provider.clear();

    expect(provider.kanjis, isA<ViewIdle<List<Kanji>>>());
    expect(provider.radicals, isA<ViewIdle<List<KanjiRadical>>>());
    expect((provider.selectedLevel, provider.searchQuery, provider.selectedRadical), (null, '', null));
    expect(provider.byRadical, isFalse);
  });
}
