import { database } from '../../shared/db/database.js';
import { news } from '../../shared/db/tables.js';

const SEARCHED_FIELDS = ['title', 'description', 'content_html'];

/** `id` đi kèm để các bài cùng thời điểm luôn ra cùng một thứ tự giữa các trang. */
const NEWEST_FIRST = [{ column: 'created_at', order: 'desc' }, { column: 'id', order: 'desc' }];

/**
 * Bài đọc do AI soạn, nên không trả hai trường làm nó trông như báo thật: `source` (dữ
 * liệu mẫu gán bài cho những cơ quan có thật) và `views` (gieo sẵn từ lúc nạp mẫu). Dữ
 * liệu trong bảng giữ nguyên.
 */
const PUBLIC_FIELDS = ['title', 'description', 'content_html', 'image_url', 'audio_url', 'level', 'createdAt', 'updatedAt'];

/** Mọi truy vấn MySQL của tin tức. */
export const createNewsRepository = ({ db = database } = {}) => {
  const find = () => db.on()(news.name).select(news.columns(PUBLIC_FIELDS));

  return {
    async findPage({ filter, skip, limit }) {
      const rows = await find().where(news.matching(filter, SEARCHED_FIELDS)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(news.fromRow);
    },

    async count(filter) {
      const [{ total }] = await db.on()(news.name).where(news.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
      return total;
    },

    /** Đọc một bài. Không đếm lượt xem (xem `PUBLIC_FIELDS`). */
    async findById(id) {
      return news.fromRow(await find().where({ id }).first());
    },

    async findLevel(id) {
      return news.fromRow(await db.on()(news.name).where({ id }).first(news.columns(['level'])));
    },

    /** `level: null` là các bài chưa gán cấp. */
    async findRelated({ excludeId, level, limit }) {
      const rows = await find().where(news.matching({ level })).whereNot('id', excludeId).orderBy(NEWEST_FIRST).limit(limit);
      return rows.map(news.fromRow);
    },
  };
};

export const newsRepository = createNewsRepository();
