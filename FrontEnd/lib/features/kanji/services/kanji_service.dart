import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../srs/models/srs_progress.dart';
import '../models/kanji.dart';
import '../models/kanji_radical.dart';

class KanjiService {
  KanjiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static const pageSize = 20;

  /// Kho Kanji theo thứ tự giáo trình; lưu ngoại tuyến được vì không phụ thuộc người xem.
  /// [radical]: chỉ chữ thuộc bộ thủ số này (1–214).
  Future<Paged<Kanji>> list({int page = 1, int limit = pageSize, String? level, int? radical}) async {
    final query = Uri(queryParameters: {
      'page': '$page',
      'limit': '$limit',
      if (level != null) 'level': level,
      if (radical != null) 'radical': '$radical',
    }).query;
    return Paged.fromJson(await _client.get('/kanji?$query', cache: true), Kanji.fromJson);
  }

  /// Các bộ thủ có chữ trong [level] (mọi cấp khi `null`), bộ nhiều chữ trước.
  Future<List<KanjiRadical>> radicals({String? level}) async {
    final query = Uri(queryParameters: {if (level != null) 'level': level}).query;
    return listOf(await _client.get('/kanji/radicals?$query', cache: true), KanjiRadical.fromJson);
  }

  /// Tối đa 50 chữ khớp [keyword] trên chữ, Hán Việt, âm On/Kun hoặc nghĩa.
  Future<List<Kanji>> search(String keyword, {String? level}) async {
    final query = Uri(queryParameters: {'keyword': keyword, if (level != null) 'level': level}).query;
    return listOf(await _client.get('/kanji/search?$query'), Kanji.fromJson);
  }

  /// Chi tiết một chữ kèm thẻ ôn của người đang xem.
  ///
  /// Không đặt `cache`: trạng thái "đã thêm vào ôn tập" đổi sau mỗi lần bấm,
  /// bản lưu ngoại tuyến sẽ hiện trạng thái cũ (giống chi tiết từ vựng). Mất mạng
  /// thì lấy nội dung chữ từ danh sách đã tải, không kèm thẻ ôn.
  Future<Kanji> detail(String id) async => objectOf(await _client.get('/kanji/$id', listedIn: '/kanji'), Kanji.fromJson);

  /// Thêm chữ vào lịch ôn: tạo thẻ hộp 1, hoặc trả thẻ đã có (bấm hai lần
  /// vẫn một thẻ). Không cộng XP — XP đến từ các lượt ôn.
  Future<SrsProgress> addToReview(String id) async =>
      objectOf(await _client.post('/kanji/$id/mark-learned', const {}), SrsProgress.fromJson);

  /// Gỡ chữ khỏi lịch ôn cùng toàn bộ tiến độ ôn của nó.
  Future<void> removeFromReview(String id) => _client.delete('/kanji/$id/mark-learned');
}
