import News from '../../../model/News.js';

/** `_id` đi kèm để các bài cùng thời điểm luôn ra cùng một thứ tự giữa các trang. */
const NEWEST_FIRST = { createdAt: -1, _id: -1 };

/**
 * Bài đọc do AI soạn, nên không trả hai trường làm nó trông như báo thật:
 * `source` (dữ liệu mẫu gán bài cho những cơ quan có thật) và `views` (gieo sẵn
 * từ lúc nạp mẫu). Dữ liệu trong DB giữ nguyên.
 */
const PUBLIC_FIELDS = '-source -views';

/** Mọi truy vấn Mongoose của tin tức. */
export const createNewsRepository = ({ News: model }) => ({
  findPage({ filter, skip, limit }) {
    return model.find(filter).select(PUBLIC_FIELDS).sort(NEWEST_FIRST).skip(skip).limit(limit).lean();
  },

  count(filter) {
    return model.countDocuments(filter);
  },

  /** Đọc một bài. Không đếm lượt xem (xem `PUBLIC_FIELDS`). */
  findById(id) {
    return model.findById(id).select(PUBLIC_FIELDS).lean();
  },

  findLevel(id) {
    return model.findById(id).select('level').lean();
  },

  /** `level: null` khớp cả bài không có trường cấp độ. */
  findRelated({ excludeId, level, limit }) {
    return model.find({ _id: { $ne: excludeId }, level }).select(PUBLIC_FIELDS).sort(NEWEST_FIRST).limit(limit).lean();
  },
});

export const newsRepository = createNewsRepository({ News });
