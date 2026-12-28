import { database } from '../../shared/db/database.js';
import { easiestFirst, likePattern } from '../../shared/db/define-table.js';
import { kanjis, vocabularies } from '../../shared/db/tables.js';

const WORD_FIELDS = ['word', 'hiragana', 'hanviet', 'meaning', 'level'];

/**
 * Từ ghép Hán tự (hai chữ trở lên, có thể kèm đuôi hiragana như 合理的な): âm Hán Việt của
 * nó mới thật sự gợi được nghĩa; 何とか → "HÀ" hay 湧く → "DŨNG" thì không.
 */
export const KANJI_COMPOUND = /^[一-鿿々]{2,}[぀-ゟ]*$/;

/** Truy vấn MySQL của Đoán nghĩa qua Hán Việt. Chỉ đọc. */
export const createHanvietRepository = ({ db = database } = {}) => {
  /** Từ có âm Hán Việt: trường trống nghĩa là từ thuần kana, không có cầu nào. */
  const wordsWithHanviet = () => db.on()(vocabularies.name)
    .select(vocabularies.columns(WORD_FIELDS))
    .whereNotNull('hanviet')
    .whereNot('hanviet', '');

  return {
    async findKanji(id) {
      return kanjis.fromRow(await db.on()(kanjis.name).where({ id }).first(kanjis.columns(['character', 'hanviet', 'meaning', 'level'])));
    },

    /** Từ chứa chữ [character], cấp dễ trước, từ chưa gán cấp xuống cuối. */
    async wordsContaining({ character, limit }) {
      const rows = await wordsWithHanviet()
        .where('word', 'like', likePattern(character))
        .orderByRaw(...easiestFirst(vocabularies))
        .orderBy('id')
        .limit(limit);
      return rows.map(vocabularies.fromRow);
    },

    /** Từ ngẫu nhiên có âm Hán Việt của một cấp. */
    async sampleWords({ level, size }) {
      const rows = await wordsWithHanviet()
        .where({ level })
        .whereRaw('word REGEXP ?', [KANJI_COMPOUND.source])
        .orderByRaw('RAND()')
        .limit(size);
      return rows.map(vocabularies.fromRow);
    },
  };
};

export const hanvietRepository = createHanvietRepository();

export default hanvietRepository;
