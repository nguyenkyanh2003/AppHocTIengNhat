import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../models/daily_quests.dart';

/// Nhiệm vụ hằng ngày. Không đặt `cache`: tiến độ đổi sau mỗi lần học. Số XP
/// thưởng do server quyết, client không gửi gì lúc nhận.
class QuestService {
  QuestService({ApiClient? client}) : _apiClient = client ?? ApiClient();

  final ApiClient _apiClient;

  Future<DailyQuests> today() async => objectOf(await _apiClient.get('/quest/today'), DailyQuests.fromJson);

  Future<QuestClaim> claim() async => objectOf(await _apiClient.post('/quest/today/claim', {}), QuestClaim.fromJson);
}
