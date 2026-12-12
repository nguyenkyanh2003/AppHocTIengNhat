import assert from 'node:assert/strict';
import test from 'node:test';

import { createHomeTodayService, HOME_LESSON_LIMIT } from '../src/modules/progress/home-today.service.js';

const words = (count) => Array.from({ length: count }, (_, index) => ({ _id: `w${index}`, word: `từ ${index}` }));

/** Service giả của ba module, ghi lại lời gọi; không chạm MongoDB. */
const fakes = ({ progress = [], lessons = [], vocabulary = words(0) } = {}) => {
  const calls = { lessons: [], vocabulary: [] };
  return {
    calls,
    deps: {
      lessonProgress: { listProgress: async () => progress },
      lessons: {
        list: async (query) => {
          calls.lessons.push(query);
          return { items: lessons, page: 1, limit: query.limit, total: lessons.length };
        },
      },
      vocabulary: {
        list: async (query) => {
          calls.vocabulary.push(query);
          const start = (query.page - 1) * query.limit;
          return { items: vocabulary.slice(start, start + query.limit), total: vocabulary.length };
        },
      },
    },
  };
};

test('bài tiếp theo lấy theo trình độ của bài vừa học gần nhất, không theo hồ sơ', async () => {
  const progress = [{ lesson: { _id: 'l9', level: 'N4' } }, { lesson: { _id: 'l1', level: 'N5' } }];
  const { deps, calls } = fakes({ progress, lessons: [{ _id: 'l9' }] });

  const view = await createHomeTodayService(deps).today({ userId: 'u1', level: 'N5', wordLevel: 'N5', day: 3 });

  assert.equal(view.lesson_level, 'N4');
  assert.deepEqual(calls.lessons, [{ page: 1, limit: HOME_LESSON_LIMIT, level: 'N4' }]);
  assert.deepEqual(view.lesson_progress, progress, 'tiến độ trả nguyên dạng để app dùng lại parser cũ');
  assert.deepEqual(view.lessons, [{ _id: 'l9' }]);
});

test('chưa học bài nào thì theo trình độ trong hồ sơ', async () => {
  const { deps, calls } = fakes();

  const view = await createHomeTodayService(deps).today({ userId: 'u1', level: 'N3', wordLevel: 'N5', day: 0 });

  assert.equal(view.lesson_level, 'N3');
  assert.equal(calls.lessons[0].level, 'N3');
});

test('từ của ngày: đổi theo số ngày, đi vòng hết kho; kho rỗng thì null', async () => {
  const { deps } = fakes({ vocabulary: words(5) });
  const service = createHomeTodayService(deps);
  const wordOf = async (day) => (await service.today({ userId: 'u1', level: 'N5', wordLevel: 'N5', day })).word_of_day;

  assert.equal((await wordOf(0))._id, 'w0');
  assert.equal((await wordOf(3))._id, 'w3');
  assert.equal((await wordOf(8))._id, 'w3', 'ngày 8 trên kho 5 từ quay lại từ thứ 3');

  const empty = createHomeTodayService(fakes().deps);
  assert.equal((await empty.today({ userId: 'u1', level: 'N5', wordLevel: 'N5', day: 4 })).word_of_day, null);
});

test('từ của ngày lấy đúng trình độ được hỏi và chỉ một từ mỗi trang', async () => {
  const { deps, calls } = fakes({ vocabulary: words(4) });

  await createHomeTodayService(deps).today({ userId: 'u1', level: 'N5', wordLevel: 'N4', day: 2 });

  assert.deepEqual(calls.vocabulary, [
    { userId: 'u1', page: 1, limit: 1, level: 'N4' },
    { userId: 'u1', page: 3, limit: 1, level: 'N4' },
  ]);
});
