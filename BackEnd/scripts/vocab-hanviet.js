/**
 * Âm Hán Việt cho từ vựng còn trống — phần thuần của `import-vocab-hanviet.js`.
 *
 * Âm của từ ghép từ âm Hán Việt của từng chữ Kanji trong kho Kanji, theo đúng
 * cách kho đang ghi: chữ in hoa, cách nhau bằng dấu cách, bỏ kana
 * (起きる → "KHỞI", 自転車 → "TỰ CHUYỂN XA"). `々` lặp lại chữ đứng trước.
 *
 * Từ có một chữ Kanji không có trong kho (箸, 鋏...) thì bỏ qua — thà để trống
 * còn hơn ghép thiếu một âm.
 */

const KANJI = /[一-鿿]/u;

/**
 * Âm soạn tay, dùng thay cho âm ghép: từ có chữ ngoài kho Kanji (箸, 鋏...) và
 * từ mà chữ đa âm đọc khác âm chính của chữ (行 trong 二行 là "hàng", không phải
 * "hành").
 */
export const HANVIET_OVERRIDES = Object.freeze({
  二行: 'NHỊ HÀNG',
  鋏: 'GIÁP',
  箸: 'TRỢ',
  咳: 'KHÁI',
  痒い: 'DƯƠNG',
  袖: 'TỤ',
  挨拶: 'AI TẠT',
  処方箋: 'XỨ PHƯƠNG TIÊN',
  腫れる: 'THŨNG',
  捻挫: 'NIỆP TỎA',
  身分証明書: 'THÂN PHÂN CHỨNG MINH THƯ',
});
const REPEAT = '々';

/** Âm Hán Việt ghép cho [word]; `null` khi từ không có Kanji hoặc thiếu âm của một chữ. */
export const composeHanviet = (word, hanvietOf) => {
  const parts = [];
  let previous = null;
  for (const character of word ?? '') {
    const kanji = character === REPEAT ? previous : KANJI.test(character) ? character : null;
    if (!kanji) continue;
    const reading = hanvietOf.get(kanji);
    if (!reading) return null;
    parts.push(reading.normalize('NFC').toLocaleUpperCase('vi'));
    previous = kanji;
  }
  return parts.length > 0 ? parts.join(' ') : null;
};

/**
 * @param vocabularies `[{ _id, word, hanviet }]`
 * @param kanji        `[{ character, hanviet }]`
 * @returns `[{ id, word, hanviet }]` — chỉ từ đang trống âm Hán Việt
 */
export const planVocabularyHanviet = ({ vocabularies, kanji, overrides = HANVIET_OVERRIDES }) => {
  const hanvietOf = new Map(kanji.filter((item) => item.hanviet).map((item) => [item.character, item.hanviet]));
  return vocabularies.flatMap((vocabulary) => {
    const override = overrides[vocabulary.word];
    // Âm soạn tay sửa luôn âm ghép máy đã ghi trước đó (cùng nguồn, nên an toàn).
    if (override && vocabulary.hanviet !== override && (!vocabulary.hanviet || vocabulary.hanviet === composeHanviet(vocabulary.word, hanvietOf))) {
      return [{ id: vocabulary._id, word: vocabulary.word, hanviet: override }];
    }
    if (typeof vocabulary.hanviet === 'string' && vocabulary.hanviet.trim() !== '') return [];
    const hanviet = composeHanviet(vocabulary.word, hanvietOf);
    return hanviet ? [{ id: vocabulary._id, word: vocabulary.word, hanviet }] : [];
  });
};
