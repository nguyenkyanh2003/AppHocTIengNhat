import { database } from '../../shared/db/database.js';
import { grammars, kanjis, lessons, news, vocabularies } from '../../shared/db/tables.js';

/**
 * Bảng và trường lấy về của từng nhóm: đủ để xếp hạng và dựng kết quả, không gồm nội dung
 * HTML, ví dụ hay lời thoại video, là phần nặng mà màn tìm kiếm không dùng.
 */
export const SEARCH_SOURCES = Object.freeze({
  vocabulary: { table: vocabularies, fields: ['word', 'hiragana', 'hanviet', 'meaning', 'level', 'image_url'] },
  kanji: { table: kanjis, fields: ['character', 'hanviet', 'onyomi', 'kunyomi', 'meaning', 'level'] },
  lesson: { table: lessons, fields: ['title', 'description', 'level'] },
  grammar: { table: grammars, fields: ['title', 'structure', 'meaning', 'level'] },
  news: { table: news, fields: ['title', 'description', 'image_url', 'level'] },
});

/** Cột JSON (âm On, âm Kun) đọc như một chuỗi để so mẫu. */
const JSON_LISTS = new Set(['onyomi', 'kunyomi']);

/** Mọi truy vấn MySQL của tìm kiếm chung. Service chỉ biết tên nhóm. */
export const createSearchRepository = ({ db = database } = {}) => ({
  /**
   * **Mọi** bản ghi có một trường khớp mẫu của nó trong [patterns] (`{ trường: RegExp }`),
   * theo `id` để hoà điểm vẫn ra cùng thứ tự. Không `LIMIT`: cắt trước khi xếp hạng làm mất
   * bản ghi khớp trọn nằm sau (gõ か không ra trợ từ か). Trường lấy về đã gọn: tệ nhất là
   * từ khoá một ký tự như `a`, khoảng 1.500 từ vựng và 180 KB với dữ liệu 2026-11.
   */
  async findMatches(type, { patterns, filter = {} }) {
    const source = SEARCH_SOURCES[type];
    if (!source) throw new Error(`Nhóm tìm kiếm không hợp lệ: ${type}`);
    const { table, fields } = source;
    const rows = await db.on()(table.name)
      .select(table.columns(fields))
      .where(table.matching(filter))
      .where((query) => {
        for (const [field, pattern] of Object.entries(patterns)) {
          const column = JSON_LISTS.has(field) ? 'CAST(?? AS CHAR)' : '??';
          query.orWhereRaw(`REGEXP_LIKE(${column}, ?, 'i')`, [table.column(field), pattern.source]);
        }
      })
      .orderBy('id');
    // Cột JSON có thêm ngoặc và dấu nháy của cú pháp, nên so lại trên giá trị thật.
    return rows.map(table.fromRow).filter((doc) =>
      Object.entries(patterns).some(([field, pattern]) => [doc[field] ?? []].flat().some((value) => pattern.test(value))));
  },
});

export const searchRepository = createSearchRepository();
