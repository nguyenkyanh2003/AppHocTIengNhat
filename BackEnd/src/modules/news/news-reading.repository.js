import Kanji from '../../../model/Kanji.js';
import News from '../../../model/News.js';
import Vocabulary from '../../../model/Vocabulary.js';

/** Truy vấn Mongoose của chế độ đọc: nội dung bài và từ điển để cắt chữ. */
export const createNewsReadingRepository = ({
  News: newsModel = News,
  Vocabulary: vocabularyModel = Vocabulary,
  Kanji: kanjiModel = Kanji,
} = {}) => ({
  /** Đọc nội dung **không** cộng lượt xem: lượt xem đã cộng khi mở bài. */
  findContent(id) {
    return newsModel.findById(id).select('title content_html').lean();
  },

  /** Từ cấp thấp trước, để mặt chữ có nhiều nghĩa lấy nghĩa dễ nhất làm nghĩa chính. */
  findWords() {
    return vocabularyModel.find({}).select('word hiragana meaning hanviet level').sort({ level: -1, _id: 1 }).lean();
  },

  findKanji() {
    return kanjiModel.find({}).select('character hanviet meaning').lean();
  },
});

export const newsReadingRepository = createNewsReadingRepository();
