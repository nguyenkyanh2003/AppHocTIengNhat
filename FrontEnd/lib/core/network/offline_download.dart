/// Số yêu cầu chạy cùng lúc: đủ nhanh mà không dội hàng chục yêu cầu vào máy chủ.
const _batch = 5;

/// Trang ngữ pháp, Kanji, từ vựng nhiều nhất tải cho mỗi danh sách.
const _maxPages = 5;
const _lessonDetails = 20;

Future<void> forEachOfflinePage(
  Iterable<String> endpoints,
  Future<void> Function(String) load,
) async {
  final all = endpoints.toList();
  for (var i = 0; i < all.length; i += _batch) {
    await Future.wait(all.skip(i).take(_batch).map(load));
  }
}

/// Tải nội dung của trình độ [level], khớp đúng đường dẫn, thứ tự tham số và
/// kích thước trang mà các màn học gọi: sai một chỗ là mất mạng không tìm thấy.
///
/// Không tải chi tiết từng chữ, từng mẫu: danh sách đã mang đủ nội dung, màn
/// chi tiết lấy lại từ đó (`ApiClient.get(listedIn:)`).
Future<int> downloadOfflineContent(
  Future<dynamic> Function(String) download, {
  required String level,
  required bool lessons,
  required bool vocabulary,
  required bool kanji,
  required bool grammar,
}) async {
  final queued = <String>{};
  List<Map> itemsOf(dynamic response) => (response['data'] as List).whereType<Map>().toList();

  Future<void> list(String path, {String? level, String suffix = '', bool allPages = false}) async {
    String endpoint(int page) => '$path?page=$page&limit=20${level == null ? '' : '&level=$level'}$suffix';
    final response = await download(endpoint(1));
    if (!allPages) return;
    final pages = response['totalPages'] as int? ?? 1;
    for (var page = 2; page <= pages && page <= _maxPages; page++) {
      queued.add(endpoint(page));
    }
  }

  Future<void> lessonGroup() async {
    final ids = <String>{};
    // Bài của trình độ mình trước, còn chỗ mới tới bài khác.
    for (final query in ['&level=$level', '']) {
      for (final item in itemsOf(await download('/lesson?page=1&limit=20$query'))) {
        if (item['_id'] case final String id when id.isNotEmpty) ids.add(id);
      }
    }
    queued.addAll([
      for (final other in ['N5', 'N4', 'N3'])
        if (other != level) '/lesson?page=1&limit=20&level=$other',
      for (final id in ids.take(_lessonDetails)) '/lesson/${Uri.encodeComponent(id)}',
    ]);
  }

  Future<void> vocabularyGroup() async {
    await list('/vocabulary');
    await list('/vocabulary', level: level, allPages: true);
    for (final set in itemsOf(await download('/vocabulary/sets?level=$level'))) {
      if (set['id'] case final String id) queued.add('/vocabulary/sets/${Uri.encodeComponent(id)}');
    }
  }

  Future<void> levelled(String path, {String suffix = ''}) async {
    await list(path, suffix: suffix);
    await list(path, level: level, suffix: suffix, allPages: true);
    queued.addAll([
      for (final other in ['N5', 'N4', 'N3', 'N2', 'N1'])
        if (other != level) '$path?page=1&limit=20&level=$other$suffix',
    ]);
  }

  final groups = [
    if (lessons) lessonGroup(),
    if (vocabulary) vocabularyGroup(),
    if (kanji) levelled('/kanji'),
    if (grammar) levelled('/grammar', suffix: '&sortBy=course'),
  ];
  await Future.wait(groups);
  await forEachOfflinePage(queued, (endpoint) async {
    await download(endpoint);
  });
  return groups.length;
}
