/**
 * Luật nhiệm vụ hằng ngày, viết dưới dạng hàm thuần: chọn ba nhiệm vụ của
 * một ngày và đọc tiến độ từ các hoạt động đã ghi hôm đó.
 *
 * Tiến độ không lưu riêng ở đâu cả. Mọi hoạt động học đã nằm trong
 * `ActivityEvent` kèm khoá ngày, nên "hôm nay ôn bao nhiêu thẻ" là một phép
 * đếm — không có đường ghi thứ hai nào có thể lệch với nhật ký.
 */

/** Nhiệm vụ đếm số lần một loại hoạt động học xảy ra trong ngày. */
export const ACTIVITY_QUESTS = Object.freeze({
  lesson_items: { type: 'lesson.progress', goal: 5, title: (goal) => `Học ${goal} mục trong bài` },
  exercise: { type: 'exercise.submit', goal: 1, title: () => 'Làm 1 bài tập' },
  review: { type: 'srs.review', goal: 15, title: (goal) => `Ôn ${goal} thẻ` },
  lesson_complete: { type: 'lesson.complete', goal: 1, title: () => 'Học xong 1 bài' },
});

/**
 * Thứ tự lấp chỗ khi người học chưa có đủ thói quen để chọn theo: người mới
 * chưa có thẻ ôn nào, nên "ôn 15 thẻ" xếp sau hai nhiệm vụ ai cũng làm được.
 */
const FALLBACK_ORDER = Object.freeze(['lesson_items', 'exercise', 'review', 'lesson_complete']);

/** Nhiệm vụ thứ ba luôn là mục tiêu XP của ngày — đúng con số người học tự đặt. */
export const XP_QUEST_ID = 'xp_goal';

/** Số ngày nhìn lại để biết người học hay làm gì. */
export const HABIT_WINDOW_DAYS = 14;

/** FNV-1a 32 bit: cùng người, cùng ngày luôn ra cùng số. */
const hashOf = (text) => {
  let hash = 0x811c9dc5;
  for (let index = 0; index < text.length; index += 1) {
    hash ^= text.charCodeAt(index);
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash;
};

/** Xáo trộn ổn định theo hạt giống (Fisher–Yates với LCG). */
const seededShuffle = (items, seed) => {
  const result = [...items];
  let state = seed || 1;
  for (let index = result.length - 1; index > 0; index -= 1) {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    const pick = state % (index + 1);
    [result[index], result[pick]] = [result[pick], result[index]];
  }
  return result;
};

/**
 * Hai nhiệm vụ hoạt động của ngày, ưu tiên loại người học đã làm trong
 * [HABIT_WINDOW_DAYS] ngày trước — nhiệm vụ nằm trong thói quen thì làm được,
 * nhiệm vụ lạ hoắc chỉ là thêm một dòng chưa xong.
 *
 * `recentTypes` phải tính từ những ngày **trước** hôm nay: nếu tính cả hôm
 * nay, làm một bài tập giữa ngày sẽ đổi luôn danh sách nhiệm vụ đang hiện.
 */
export const pickActivityQuests = ({ userId, dayKey, recentTypes }) => {
  const habits = new Set(recentTypes);
  const preferred = Object.keys(ACTIVITY_QUESTS).filter((id) => habits.has(ACTIVITY_QUESTS[id].type));
  const chosen = seededShuffle(preferred, hashOf(`${userId}:${dayKey}`)).slice(0, 2);
  for (const id of FALLBACK_ORDER) {
    if (chosen.length === 2) break;
    if (!chosen.includes(id)) chosen.push(id);
  }
  return chosen;
};

/**
 * Ba nhiệm vụ kèm tiến độ. `counts` là số event theo loại trong ngày;
 * `studyXp` là XP từ hoạt động học (không tính thưởng huy hiệu hay thưởng
 * nhiệm vụ — nhận thưởng không phải là học).
 */
export const questsView = ({ activityIds, counts, studyXp, dailyGoal }) => {
  const quests = activityIds.map((id) => {
    const { type, goal, title } = ACTIVITY_QUESTS[id];
    const progress = Math.min(counts[type] ?? 0, goal);
    return { id, title: title(goal), progress, goal, completed: progress >= goal };
  });

  const xpProgress = Math.min(studyXp, dailyGoal);
  quests.push({
    id: XP_QUEST_ID,
    title: `Đạt ${dailyGoal} XP hôm nay`,
    progress: xpProgress,
    goal: dailyGoal,
    completed: xpProgress >= dailyGoal,
  });

  return quests;
};

/** Khoá ngày `YYYY-MM-DD` lùi [days] ngày — phép tính trên lịch, không theo giờ. */
export const shiftDay = (dayKey, days) => {
  const date = new Date(`${dayKey}T00:00:00Z`);
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
};
