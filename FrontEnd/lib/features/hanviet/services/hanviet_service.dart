import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../models/hanviet.dart';

/// Đoán nghĩa qua Hán Việt. Không đặt `cache`: họ từ nhỏ, tải lại nhanh; trò luyện mỗi lượt một bộ câu mới.
class HanvietService {
  HanvietService({ApiClient? client}) : _apiClient = client ?? ApiClient();

  final ApiClient _apiClient;

  Future<KanjiFamily> family(String kanjiId) async =>
      objectOf(await _apiClient.get('/hanviet/kanji/$kanjiId'), KanjiFamily.fromJson);

  /// Đưa một từ vào lịch ôn (thẻ hộp 1, gặp lại sau 24 giờ). Từ đã có thẻ thì
  /// server giữ nguyên lịch cũ, nên gửi lại không hại gì.
  Future<void> addToReview(String vocabularyId) =>
      _apiClient.post('/vocabulary/$vocabularyId/mark-learned', const {});

  Future<List<HanvietQuestion>> quiz({required String level, int count = 10}) async =>
      listOf(await _apiClient.get('/hanviet/quiz?level=$level&count=$count'), HanvietQuestion.fromJson);
}
