import ActivityEvent from '../../../model/ActivityEvent.js';

/**
 * Đọc nhật ký hoạt động cho nhiệm vụ hằng ngày. Chỉ đọc: thưởng nhiệm vụ
 * được ghi qua `streakService.recordActivity`, cùng một đường với mọi XP khác.
 *
 * Dùng `find`/`distinct` chứ không `aggregate`: Mongoose chỉ ép `user` sang
 * ObjectId ở các lệnh này, một id dạng chuỗi lọt vào `$match` sẽ khớp 0 bản ghi.
 */
export const createQuestRepository = ({ ActivityEvent: eventModel = ActivityEvent } = {}) => ({
  /** Event của một ngày — chỉ loại và XP, đủ để đếm. */
  eventsOfDay({ userId, dayKey }) {
    return eventModel.find({ user: userId, day_key: dayKey }).select('type xp_delta').lean();
  },

  /** Các loại hoạt động đã có trong khoảng `[fromDay, beforeDay)`. */
  typesBetween({ userId, fromDay, beforeDay }) {
    return eventModel.distinct('type', { user: userId, day_key: { $gte: fromDay, $lt: beforeDay } });
  },

  async hasEvent({ userId, eventKey }) {
    return (await eventModel.exists({ user: userId, event_key: eventKey })) !== null;
  },
});

export const questRepository = createQuestRepository();

export default questRepository;
