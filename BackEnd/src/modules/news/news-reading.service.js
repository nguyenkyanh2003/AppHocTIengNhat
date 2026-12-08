import { ApiError } from '../../shared/http/api-error.js';
import { buildDictionary, buildReading } from './news-reading.js';
import { newsReadingRepository } from './news-reading.repository.js';

/** Từ điển nạp một lần rồi giữ trong bộ nhớ; từ vựng hiếm khi đổi. */
const DICTIONARY_TTL_MS = 10 * 60 * 1000;

/**
 * Chế độ đọc của bài tin (xem `news-reading.js`). Từ điển dựng từ toàn bộ
 * `Vocabulary` và `Kanji`, giữ [ttlMs] rồi mới nạp lại, để mỗi lần mở bài
 * không phải đọc lại vài nghìn từ.
 */
export const createNewsReadingService = ({
  repository = newsReadingRepository,
  now = () => Date.now(),
  ttlMs = DICTIONARY_TTL_MS,
} = {}) => {
  let cached = null;

  const dictionary = async () => {
    if (cached && now() - cached.at < ttlMs) return cached.value;
    const [words, kanji] = await Promise.all([repository.findWords(), repository.findKanji()]);
    cached = { at: now(), value: buildDictionary({ words, kanji }) };
    return cached.value;
  };

  return {
    async reading(id) {
      const news = await repository.findContent(id);
      if (!news) throw ApiError.notFound('Không tìm thấy tin tức.');
      return buildReading({ title: news.title, html: news.content_html }, await dictionary());
    },
  };
};

export const newsReadingService = createNewsReadingService();
