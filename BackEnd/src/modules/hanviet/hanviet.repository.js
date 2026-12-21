import Kanji from '../../../model/Kanji.js';
import Vocabulary from '../../../model/Vocabulary.js';
import { escapeRegExp } from '../../shared/utils/regexp.js';

const WORD_FIELDS = 'word hiragana hanviet meaning level';

/** Từ có âm Hán Việt: trường trống nghĩa là từ thuần kana, không có cầu nào. */
const HAS_HANVIET = { hanviet: { $nin: [null, ''] } };

/**
 * Từ ghép Hán tự (hai chữ trở lên, có thể kèm đuôi hiragana như 合理的な): âm
 * Hán Việt của nó mới thật sự gợi được nghĩa; 何とか → "HÀ" hay 湧く → "DŨNG"
 * thì không. Dựng từ chuỗi để `\u` thành chính ký tự trong `source`: regex này
 * chạy ở MongoDB, không hiểu cú pháp `\u` của JavaScript.
 */
export const KANJI_COMPOUND = new RegExp('^[一-鿿々]{2,}[぀-ゟ]*$');

/** Truy vấn Mongoose của Đoán nghĩa qua Hán Việt. Chỉ đọc. */
export const createHanvietRepository = ({ Kanji: kanjiModel = Kanji, Vocabulary: vocabularyModel = Vocabulary } = {}) => ({
  findKanji(id) {
    return kanjiModel.findById(id).select('character hanviet meaning level').lean();
  },

  /**
   * Từ chứa chữ [character], cấp dễ trước. Sort `level: -1` vì chuỗi `N5` lớn
   * hơn `N1`; từ chưa gán cấp (`null`) xuống cuối.
   */
  wordsContaining({ character, limit }) {
    return vocabularyModel
      .find({ word: { $regex: escapeRegExp(character) }, ...HAS_HANVIET })
      .select(WORD_FIELDS)
      .sort({ level: -1, _id: 1 })
      .limit(limit)
      .lean();
  },

  /** Từ ngẫu nhiên có âm Hán Việt của một cấp. */
  sampleWords({ level, size }) {
    return vocabularyModel.aggregate([
      { $match: { level, word: { $regex: KANJI_COMPOUND }, ...HAS_HANVIET } },
      { $sample: { size } },
      { $project: { word: 1, hiragana: 1, hanviet: 1, meaning: 1, level: 1 } },
    ]);
  },
});

export const hanvietRepository = createHanvietRepository();

export default hanvietRepository;
