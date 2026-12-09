import { ApiError } from '../../shared/http/api-error.js';

/**
 * Chính sách XP và mốc huy hiệu — nguồn **duy nhất** quyết định một hoạt động
 * đáng bao nhiêu XP và có tính là ngày học hay không.
 *
 * Tách khỏi `streak.service.js` vì đây là thứ thay đổi theo quyết định sản
 * phẩm (đổi số XP, thêm loại hoạt động) chứ không theo cơ chế ghi dữ liệu, và
 * vì mọi event ghi ra đều phải đóng dấu phiên bản chính sách đã dùng — muốn
 * đóng dấu được thì chính sách phải là một thứ có danh tính, không phải mấy
 * hằng số rải trong service.
 *
 * Lỗi cũ mà file này tồn tại để chặn: mỗi module tự chọn số XP, và
 * `POST /streak/add-xp` nhận thẳng `amount` từ client không trần. Ở đây không
 * có tham số nào của caller đi thẳng vào con số trả về — trừ các ngoại lệ
 * được khai báo tường minh và kiểm chặt bên dưới (`exercise.submit` và
 * `listening.submit` đọc cờ chấm của server, `achievement.unlock` đọc cấu hình
 * Achievement của server).
 */

/**
 * Đóng dấu vào mọi `ActivityEvent` và vào tóm tắt `UserStreak`.
 *
 * Cần cho migration và cho việc đọc lại lịch sử: một event 5 XP ghi hôm nay
 * và một event 5 XP ghi sau lần đổi bảng giá không có ý nghĩa như nhau, và
 * không có cách nào phân biệt nếu không lưu phiên bản tại thời điểm ghi.
 */
export const POLICY_VERSION = 'streak-policy@2026-11-24';

/** Thang mốc streak duy nhất, dùng cho cả huy hiệu lẫn thông báo. */
export const STREAK_MILESTONES = Object.freeze([7, 14, 30, 50, 100, 365]);

/**
 * Dấu mốc chuỗi ngày vừa vượt qua — 0 XP, chỉ để không báo lại lần hai.
 *
 * XP của mốc streak nằm ở huy hiệu streak tương ứng (`achievement.unlock`),
 * không cộng thêm ở đây: một mốc chỉ được một khoản thưởng (spec §3.4).
 */
export const MILESTONE_REWARD_TYPE = 'streak.milestone';

/** Mở khoá một huy hiệu mà server tự xác minh được tiêu chí. */
export const ACHIEVEMENT_REWARD_TYPE = 'achievement.unlock';

/**
 * Quà băng ở mốc chuỗi (spec §5.2). Loại event riêng, khoá riêng
 * `streak-freeze:<user>:<mốc>`, tách khỏi mốc chuỗi và huy hiệu: huy hiệu đã
 * nhận trước Phần B vì thế không tự kéo theo băng khi người dùng mở app.
 */
export const FREEZE_GIFT_TYPE = 'streak.freeze_gift';

/**
 * Thưởng khi xong cả ba nhiệm vụ hằng ngày, người học bấm nhận. Không phải
 * hoạt động học: nhận thưởng không nối chuỗi. Khoá `daily-quests:<user>:<ngày>`
 * giữ mỗi ngày một lần.
 */
export const DAILY_QUEST_REWARD_TYPE = 'quest.daily';

/** Các mức mục tiêu XP mỗi ngày người học được chọn (spec §2, §5.1). */
export const DAILY_GOAL_OPTIONS = Object.freeze([10, 20, 30, 50]);
export const DEFAULT_DAILY_GOAL = 20;

/**
 * Khung giờ được phép nhắc học, theo giờ Việt Nam, tính cả hai đầu (spec
 * §5.3). Không nhắc trong 22:00–07:59.
 */
export const REMINDER_WINDOW = Object.freeze({ start: '08:00', end: '21:59' });
export const DEFAULT_REMINDER_TIME = '20:00';

/**
 * Trần XP cho một phần thưởng cấu hình được.
 *
 * Không phải luật nghiệp vụ mà là lưới an toàn: giá trị đi vào đây đến từ
 * bảng `Achievement` do admin nhập, và một lần gõ thừa số 0 ở đó không được
 * phép biến thành hàng triệu XP ghi vĩnh viễn vào lịch sử.
 */
const MAX_CONFIGURED_REWARD_XP = 100_000;

/**
 * Bảng XP, chép nguyên từ spec §3.4.
 *
 * `xp` là số cố định; `grade` (nếu có) là cặp giá trị chọn theo **kết quả
 * server đã chấm**. `study: false` cho hành động không phải học — chúng vẫn
 * có mặt trong bảng thay vì bị bỏ trống, để `xpFor('login')` trả 0 một cách
 * có chủ đích thay vì ném "loại không hợp lệ" và buộc caller phải nhớ danh
 * sách loại trừ ở chỗ khác.
 *
 * `perSource: true`: mỗi nguồn (một bài tập, một đề) chỉ cho tới mức cao nhất
 * của loại trong đời tài khoản — xem `rewardFor`. Hai loại này nộp được vô số
 * lượt với `attempt_id` mới, nên thiếu trần là cày được XP vô hạn bằng cách
 * nộp đi nộp lại một bài. Bài học và thẻ SRS không cần: khoá lần xảy ra của
 * chúng (theo bài, theo lịch ôn) đã chặn việc lặp.
 */
const TABLE = Object.freeze({
  'srs.review': { xp: 2, study: true },
  'lesson.progress': { xp: 2, study: true },
  'lesson.complete': { xp: 20, study: true },
  'jlpt.submit': { xp: 20, study: true, perSource: true },
  'exercise.submit': { grade: { passed: 10, failed: 5 }, study: true, perSource: true },
  // Luyện nghe chấm như bài tập: mỗi bài nghe cho tối đa 10 XP trong đời tài khoản.
  'listening.submit': { grade: { passed: 10, failed: 5 }, study: true, perSource: true },

  // Spec §3.4 dòng cuối: 0 XP và không tạo event học. Bỏ thưởng mở bài 3 XP
  // và login 10 XP từ cutover — hai khoản này là lý do chính khiến chuỗi cũ
  // nối được chỉ bằng việc đăng nhập.
  login: { xp: 0, study: false },
  'lesson.open': { xp: 0, study: false },
  'vocabulary.mark': { xp: 0, study: false },
  'srs.reset': { xp: 0, study: false },
  'srs.delete': { xp: 0, study: false },
  'srs.skip': { xp: 0, study: false },

  // Event thưởng: không tính ngày học, không tăng XP mục tiêu ngày, và tuyệt
  // đối không gọi ngược lại `recordActivity` (spec §3.4).
  [MILESTONE_REWARD_TYPE]: { xp: 0, study: false },
  [FREEZE_GIFT_TYPE]: { xp: 0, study: false },
  [DAILY_QUEST_REWARD_TYPE]: { xp: 20, study: false },
  [ACHIEVEMENT_REWARD_TYPE]: { configured: true, study: false },
});

/**
 * Danh sách loại hoạt động hợp lệ, đóng — thêm loại mới phải sửa `TABLE`.
 *
 * Là mảng đóng băng chứ không phải `Set`: `Object.freeze` trên một `Set`
 * không chặn được `add()` (phương thức đó ghi vào slot nội bộ, không phải
 * vào thuộc tính), nên một "tập hợp đóng băng" chỉ là cảm giác an toàn giả.
 */
export const ACTIVITY_TYPES = Object.freeze(Object.keys(TABLE));

/** Loại này có nằm trong bảng chính sách không (không ném lỗi). */
export const isActivityType = (type) => Object.hasOwn(TABLE, type);

const ruleFor = (type) => {
  const rule = TABLE[type];
  if (!rule) {
    throw ApiError.badRequest('Loại hoạt động không hợp lệ.', {
      code: 'UNKNOWN_ACTIVITY_TYPE',
      details: { type },
    });
  }
  return rule;
};

const configuredRewardXp = (outcome) => {
  const value = outcome?.configuredXp;
  // Không cấu hình thưởng cho mốc này: vẫn ghi event (để không cấp lại lần
  // sau) nhưng không cộng XP.
  if (value === undefined || value === null) return 0;

  const isSane =
    typeof value === 'number' &&
    Number.isSafeInteger(value) &&
    value >= 0 &&
    value <= MAX_CONFIGURED_REWARD_XP;
  if (!isSane) {
    throw ApiError.badRequest('Cấu hình XP thưởng không hợp lệ.', {
      code: 'INVALID_REWARD_CONFIG',
    });
  }
  return value;
};

/**
 * XP của một hoạt động, tính từ **kết quả server đã chấm**.
 *
 * `outcome` chỉ được đọc ở các loại khai báo tường minh trong bảng (`grade`,
 * `configured`); với
 * mọi loại khác nó bị bỏ qua hoàn toàn, nên một caller lỡ chuyển tiếp
 * `req.body` vào đây cũng không đổi được con số.
 *
 * `exercise.submit` không có `outcome` được tính là **chưa đạt** (5 XP) chứ
 * không phải đạt: thiếu kết quả chấm nghĩa là chưa chấm xong, và mặc định
 * rộng rãi ở đây là cách một bug im lặng biến thành XP phát thừa.
 */
export const xpFor = (type, outcome) => {
  const rule = ruleFor(type);
  if (rule.configured) return configuredRewardXp(outcome);
  if (rule.grade) return outcome?.passed === true ? rule.grade.passed : rule.grade.failed;
  return rule.xp;
};

/**
 * Hoạt động này có làm hôm nay thành một ngày học không.
 *
 * Tách khỏi `xpFor` vì hai câu hỏi khác nhau: một event 0 XP vẫn có thể là
 * ngày học (nếu sau này có loại như vậy), và một event có XP vẫn có thể
 * không phải ngày học (event thưởng mốc).
 */
export const countsAsStudy = (type) => ruleFor(type).study;

/**
 * XP tối đa một nguồn (một bài tập, một đề JLPT) cho trong đời tài khoản —
 * mức cao nhất của loại: bài tập 10, đề JLPT 20. `null` khi loại không giới
 * hạn theo nguồn.
 */
export const sourceCapFor = (type) => {
  const rule = ruleFor(type);
  if (!rule.perSource) return null;
  return rule.grade ? Math.max(...Object.values(rule.grade)) : rule.xp;
};

/**
 * XP của một lần làm, khi nguồn đó đã cho `awardedBefore` XP, và phần XP
 * nguồn đó còn cho được sau lần này.
 *
 * Lần làm nhận **phần chênh** giữa mức vừa đạt và số đã nhận, không bao giờ
 * âm: bài tập chưa đạt lần đầu được 5, làm lại vẫn chưa đạt được 0, làm đạt
 * được thêm 5; đã đủ 10 rồi thì làm lại được 0. Người học vẫn có lý do làm
 * lại bài chưa đạt, còn nộp đi nộp lại bài đã đạt thì không thêm gì.
 *
 * XP cày được trước khi có trần (`awardedBefore` vượt trần) không bị trừ —
 * spec §3.4: không trừ XP đã có — nhưng nguồn đó cũng không cho thêm nữa.
 *
 * @returns `{ xp, remaining }`; `remaining` là `null` với loại không có trần.
 */
export const rewardFor = (type, outcome, { awardedBefore = 0 } = {}) => {
  const earned = xpFor(type, outcome);
  const cap = sourceCapFor(type);
  if (cap === null) return { xp: earned, remaining: null };

  const xp = Math.max(0, earned - awardedBefore);
  return { xp, remaining: Math.max(0, cap - awardedBefore - xp) };
};

/**
 * Những mốc mà **chính lần ghi này** vừa vượt qua: `previous < m <= next`.
 *
 * Dùng khoảng mở-đóng thay vì so bằng (`m === next`) để một lần ghi nhảy
 * nhiều ngày — dữ liệu về trễ, hoặc migration dựng lại chuỗi — không đánh rơi
 * mốc ở giữa. Và dùng `previous` thay vì chỉ nhìn `next` để chuỗi đứt rồi học
 * lại không phát thưởng lần hai cho mốc đã qua.
 */
export const milestonesCrossed = (previousStreak, nextStreak) =>
  STREAK_MILESTONES.filter(
    (milestone) => milestone > previousStreak && milestone <= nextStreak,
  );
