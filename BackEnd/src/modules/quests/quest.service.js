import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { ApiError } from '../../shared/http/api-error.js';
import { dayKey as defaultDayKey } from '../streaks/streak-rules.js';
import { streakService } from '../streaks/streak.service.js';
import { streakSettingsService } from '../streaks/streak-settings.service.js';
import * as defaultPolicy from '../streaks/streak-policy.js';
import { HABIT_WINDOW_DAYS, pickActivityQuests, questsView, shiftDay } from './quest-rules.js';
import { questRepository } from './quest.repository.js';

const claimKey = (userId, day) => `daily-quests:${userId}:${day}`;

/**
 * Nhiệm vụ hằng ngày: ba việc nhỏ, xong cả ba thì người học bấm nhận thưởng.
 *
 * Thưởng là bấm nhận chứ không tự cộng: khoảnh khắc mở thưởng là phần người
 * học nhớ, và nhờ vậy đường ghi hoạt động học không phải xét thêm gì.
 */
export const createQuestService = ({
  repository = questRepository,
  settings = streakSettingsService,
  streak = streakService,
  unitOfWork = defaultUnitOfWork,
  policy = defaultPolicy,
  dayKey = defaultDayKey,
  clock = () => new Date(),
} = {}) => {
  const studyXpOf = (events) =>
    events
      .filter((event) => policy.isActivityType(event.type) && policy.countsAsStudy(event.type))
      .reduce((total, event) => total + (event.xp_delta ?? 0), 0);

  const countsOf = (events) => {
    const counts = {};
    for (const { type } of events) counts[type] = (counts[type] ?? 0) + 1;
    return counts;
  };

  const viewFor = async (userId, now) => {
    const day = dayKey(now);
    const [events, recentTypes, goal, claimed] = await Promise.all([
      repository.eventsOfDay({ userId, dayKey: day }),
      repository.typesBetween({ userId, fromDay: shiftDay(day, -HABIT_WINDOW_DAYS), beforeDay: day }),
      settings.get(userId),
      repository.hasEvent({ userId, eventKey: claimKey(userId, day) }),
    ]);

    const quests = questsView({
      activityIds: pickActivityQuests({ userId: String(userId), dayKey: day, recentTypes }),
      counts: countsOf(events),
      studyXp: studyXpOf(events),
      dailyGoal: goal.daily_goal_xp,
    });

    return {
      day,
      quests,
      reward_xp: policy.xpFor(policy.DAILY_QUEST_REWARD_TYPE),
      all_completed: quests.every((quest) => quest.completed),
      claimed,
    };
  };

  return {
    today({ userId }) {
      return viewFor(userId, clock());
    },

    /**
     * Nhận thưởng của hôm nay. Bấm lại (hai thiết bị, mạng chập chờn) trả
     * đúng trạng thái đã nhận với `xp_awarded: 0` thay vì báo lỗi: kết quả
     * người học muốn — đã nhận — vẫn đúng.
     */
    async claim({ userId }) {
      const now = clock();
      const view = await viewFor(userId, now);
      if (view.claimed) return { ...view, xp_awarded: 0 };
      if (!view.all_completed) {
        throw ApiError.conflict('Hôm nay còn nhiệm vụ chưa xong.', { code: 'QUESTS_NOT_COMPLETED' });
      }

      const recorded = await unitOfWork.run(({ session }) =>
        streak.recordActivity(
          {
            userId,
            type: policy.DAILY_QUEST_REWARD_TYPE,
            sourceId: view.day,
            occurrenceKey: claimKey(userId, view.day),
          },
          { session, now },
        ),
      );

      return { ...view, claimed: true, xp_awarded: recorded.xpAwarded };
    },
  };
};

export const questService = createQuestService();

export default questService;
