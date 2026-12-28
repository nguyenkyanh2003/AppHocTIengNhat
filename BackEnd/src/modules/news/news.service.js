import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { newsRepository } from './news.repository.js';

const notFound = () => ApiError.notFound('Không tìm thấy tin tức.');

export const createNewsService = ({ repository }) => ({
  /** Từ khoá khớp nguyên văn, không phân biệt hoa thường. */
  async list({ page, limit, level, search }) {
    const filter = { level, search };
    const [items, total] = await Promise.all([
      repository.findPage({ filter, skip: toSkip({ page, limit }), limit }),
      repository.count(filter),
    ]);
    return { items, total, page, limit };
  },

  async getDetail(id) {
    const news = await repository.findById(id);
    if (!news) throw notFound();
    return news;
  },

  /** Bài mới nhất cùng cấp độ với bài đang đọc, trừ chính nó. */
  async related({ id, limit }) {
    const current = await repository.findLevel(id);
    if (!current) throw notFound();
    return repository.findRelated({ excludeId: id, level: current.level ?? null, limit });
  },
});

export const newsService = createNewsService({ repository: newsRepository });
