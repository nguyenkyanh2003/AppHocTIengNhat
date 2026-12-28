import { database } from '../../shared/db/database.js';
import { activityEvents } from '../../shared/db/tables.js';

/**
 * Đọc nhật ký hoạt động cho nhiệm vụ hằng ngày. Chỉ đọc: thưởng nhiệm vụ được ghi qua
 * `streakService.recordActivity`, cùng một đường với mọi XP khác.
 */
export const createQuestRepository = ({ db = database } = {}) => {
  const eventsOf = (userId) => db.on()(activityEvents.name).where({ user_id: userId });

  return {
    /** Event của một ngày — chỉ loại và XP, đủ để đếm. */
    eventsOfDay({ userId, dayKey }) {
      return eventsOf(userId).where({ day_key: dayKey }).select('type', 'xp_delta');
    },

    /** Các loại hoạt động đã có trong khoảng `[fromDay, beforeDay)`. */
    typesBetween({ userId, fromDay, beforeDay }) {
      return eventsOf(userId).where('day_key', '>=', fromDay).where('day_key', '<', beforeDay).distinct().pluck('type');
    },

    async hasEvent({ userId, eventKey }) {
      return Boolean(await eventsOf(userId).where({ event_key: eventKey }).first('id'));
    },
  };
};

export const questRepository = createQuestRepository();

export default questRepository;
