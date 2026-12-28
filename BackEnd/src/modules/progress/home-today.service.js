import { lessonProgressService } from '../lesson-progress/lesson-progress.service.js';
import { lessonService } from '../lessons/lesson.service.js';
import { vocabularyService } from '../vocabulary/vocabulary.service.js';

/** Số bài đầu tiên của một trình độ mà Trang chủ xét để chọn bài học tiếp theo. */
export const HOME_LESSON_LIMIT = 50;

/**
 * Phần "hôm nay học gì" của Trang chủ trong một lần gọi.
 *
 * Trước đây app tự ghép từ bốn đến năm request nối nhau: tiến độ bài học, rồi
 * danh sách bài của trình độ vừa học, rồi đếm từ vựng, rồi lấy đúng một từ.
 * Server ghép giúp bằng chính các service đó, nên dữ liệu trả về giống hệt các
 * endpoint cũ (app dùng lại parser sẵn có) và luật chọn bài tiếp theo vẫn chỉ
 * nằm một chỗ, ở app. Các khối khác của Trang chủ (chuỗi ngày, nhiệm vụ, thẻ
 * đến hạn) vẫn gọi riêng để khối này hỏng không kéo khối kia hỏng theo.
 *
 * Nhận các service qua tham số để test không cần cơ sở dữ liệu.
 */
export const createHomeTodayService = ({
  lessonProgress = lessonProgressService,
  lessons = lessonService,
  vocabulary = vocabularyService,
} = {}) => {
  /**
   * Từ của ngày [day] (số thứ tự ngày theo lịch của người học): đổi lúc nửa
   * đêm, giữ nguyên suốt ngày, đi lần lượt hết kho của trình độ.
   */
  const wordOfDay = async ({ userId, level, day }) => {
    const first = await vocabulary.list({ userId, page: 1, limit: 1, level });
    if (first.total === 0 || first.items.length === 0) return null;
    const index = day % first.total;
    if (index === 0) return first.items[0];
    const page = await vocabulary.list({ userId, page: index + 1, limit: 1, level });
    return page.items[0] ?? first.items[0];
  };

  return {
    /**
     * @param level trình độ trong hồ sơ: dùng khi người học chưa học bài nào.
     * @param wordLevel trình độ lấy "từ mới hôm nay".
     */
    async today({ userId, level, wordLevel, day }) {
      const [progress, word] = await Promise.all([
        lessonProgress.listProgress(userId),
        wordOfDay({ userId, level: wordLevel, day }),
      ]);

      // Tiến độ xếp bài học gần nhất trước: tiếp tục ở trình độ của bài đó.
      const recentLevel = progress
        .map((entry) => entry?.lesson?.level)
        .find((value) => typeof value === 'string' && value.length > 0);
      const lessonLevel = recentLevel ?? level;
      const page = await lessons.list({ page: 1, limit: HOME_LESSON_LIMIT, level: lessonLevel });

      return {
        lesson_level: lessonLevel,
        lesson_progress: progress,
        lessons: page.items,
        word_of_day: word,
      };
    },
  };
};

export const homeTodayService = createHomeTodayService();

export default homeTodayService;
