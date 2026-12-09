import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../models/listening.dart';

class ListeningService {
  ListeningService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  /// Bài nghe của một quyển いろどり, kèm điểm cao nhất của người đang đăng nhập.
  Future<List<ListeningTrack>> tracks({required String book}) async {
    final query = Uri(queryParameters: {'book': book}).query;
    return listOf(await _client.get('/listening/tracks?$query'), ListeningTrack.fromJson);
  }

  /// Một lượt nghe mới: mỗi lần mở là một bộ câu hỏi khác.
  Future<ListeningSession> start(String trackId) async =>
      objectOf(await _client.get('/listening/tracks/$trackId'), ListeningSession.fromJson);

  /// Nộp bài; [answers] là mã câu hỏi → vị trí phương án đã chọn. Gửi lại đúng
  /// [attemptId] cũ thì server trả kết quả đã chấm, không cộng XP lần hai.
  Future<ListeningResult> submit(
    String trackId, {
    required String attemptId,
    required int seed,
    required Map<String, int> answers,
  }) async {
    final response = await _client.post('/listening/tracks/$trackId/submit', {
      'attempt_id': attemptId,
      'seed': seed,
      'answers': [
        for (final MapEntry(key: question, value: choice) in answers.entries) {'question_id': question, 'choice': choice},
      ],
    });
    return objectOf(response, ListeningResult.fromJson);
  }
}
