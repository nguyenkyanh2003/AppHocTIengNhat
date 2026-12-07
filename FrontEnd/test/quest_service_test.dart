import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/features/quests/services/quest_service.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(jsonEncode(body), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

const _today = {
  'day': '2026-12-03',
  'quests': [
    {'id': 'review', 'title': 'Ôn 15 thẻ', 'progress': 15, 'goal': 15, 'completed': true},
    {'id': 'exercise', 'title': 'Làm 1 bài tập', 'progress': 1, 'goal': 1, 'completed': true},
    {'id': 'xp_goal', 'title': 'Đạt 20 XP hôm nay', 'progress': 12, 'goal': 20, 'completed': false},
  ],
  'reward_xp': 20,
  'all_completed': false,
  'claimed': false,
};

void main() {
  test('đọc nhiệm vụ hôm nay thành model có kiểu', () async {
    final quests = await http.runWithClient(
      () => QuestService().today(),
      () => MockClient((request) async {
        expect('${request.method} ${request.url.path}', 'GET /api/quest/today');
        return _json({'data': _today});
      }),
    );

    expect(quests.day, '2026-12-03');
    expect(quests.quests.map((quest) => quest.id), ['review', 'exercise', 'xp_goal']);
    expect(quests.completedCount, 2);
    expect(quests.quests.last.ratio, closeTo(0.6, 1e-9));
    expect((quests.rewardXp, quests.allCompleted, quests.claimed, quests.canClaim), (20, false, false, false));
  });

  test('nhận thưởng không gửi số XP nào và đọc lại số XP server cộng', () async {
    final claim = await http.runWithClient(
      () => QuestService().claim(),
      () => MockClient((request) async {
        expect('${request.method} ${request.url.path}', 'POST /api/quest/today/claim');
        expect(jsonDecode(request.body), isEmpty);
        return _json({
          'data': {..._today, 'all_completed': true, 'claimed': true, 'xp_awarded': 20},
        });
      }),
    );

    expect(claim.xpAwarded, 20);
    expect(claim.quests.claimed, isTrue);
    expect(claim.quests.canClaim, isFalse);
  });

  test('chưa xong nhiệm vụ: lỗi 409 của server được ném ra kèm thông điệp', () async {
    await http.runWithClient(
      () async {
        await expectLater(
          QuestService().claim(),
          throwsA(isA<ApiException>().having((error) => error.message, 'message', 'Hôm nay còn nhiệm vụ chưa xong.')),
        );
      },
      () => MockClient((request) async =>
          _json({'message': 'Hôm nay còn nhiệm vụ chưa xong.', 'code': 'QUESTS_NOT_COMPLETED'}, 409)),
    );
  });
}
