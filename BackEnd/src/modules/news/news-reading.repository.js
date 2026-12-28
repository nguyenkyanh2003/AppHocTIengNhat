import { database } from '../../shared/db/database.js';
import { easiestFirst } from '../../shared/db/define-table.js';
import { kanjis, news, vocabularies } from '../../shared/db/tables.js';

/** Truy vấn MySQL của chế độ đọc: nội dung bài và từ điển để cắt chữ. */
export const createNewsReadingRepository = ({ db = database } = {}) => ({
  /** Đọc nội dung **không** cộng lượt xem: lượt xem đã cộng khi mở bài. */
  async findContent(id) {
    return news.fromRow(await db.on()(news.name).where({ id }).first(news.columns(['title', 'content_html'])));
  },

  /** Từ cấp thấp trước, để mặt chữ có nhiều nghĩa lấy nghĩa dễ nhất làm nghĩa chính. */
  async findWords() {
    const rows = await db.on()(vocabularies.name)
      .select(vocabularies.columns(['word', 'hiragana', 'meaning', 'hanviet', 'level']))
      .orderByRaw(...easiestFirst(vocabularies))
      .orderBy('id');
    return rows.map(vocabularies.fromRow);
  },

  async findKanji() {
    return (await db.on()(kanjis.name).select(kanjis.columns(['character', 'hanviet', 'meaning']))).map(kanjis.fromRow);
  },
});

export const newsReadingRepository = createNewsReadingRepository();
