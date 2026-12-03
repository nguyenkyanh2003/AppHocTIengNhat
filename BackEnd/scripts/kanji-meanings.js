/**
 * Nghĩa tiếng Việt cho Kanji N3–N1 — phần thuần của `import-kanji-meanings.js`.
 *
 * Kho N3–N1 được nhập máy từ KANJIDIC2 (xem `kanji-catalog.js`): nghĩa tiếng
 * Việt để trống, âm Hán Việt là âm **đầu tiên** KANJIDIC2 liệt kê — nhiều chữ
 * lấy nhầm âm hiếm (戦 "Khuyết", 政 "Chánh"). Các tệp
 * `data/content/kanji-vi-n{3,2,1}.json` soạn tay `{ "戦": ["Chiến", "chiến tranh"] }`.
 *
 * Chỉ sửa chữ **chưa có nghĩa tiếng Việt** — dấu hiệu chữ còn nguyên bản nhập
 * máy. Âm Hán Việt luôn ghi ở dạng Unicode NFC. Chữ đã có nghĩa (soạn tay hoặc admin đã sửa) giữ nguyên cả âm lẫn nghĩa.
 */

const isBlank = (value) => typeof value !== 'string' || value.trim() === '';

/**
 * @param kanji      `[{ _id, character, hanviet, meaning }]` trong kho
 * @param vietnamese `{ chữ: [hanviet, nghĩa] }` đã gộp từ các tệp soạn tay
 * @returns `[{ id, character, set: { meaning, hanviet? } }]`
 */
export const planKanjiMeanings = ({ kanji, vietnamese }) =>
  kanji.flatMap((item) => {
    const entry = vietnamese[item.character];
    if (!isBlank(item.meaning) || !Array.isArray(entry)) return [];
    // Âm nhập từ KANJIDIC2 ở dạng tổ hợp (NFD: "u" + dấu chấm rời) nên tìm
    // "Tục" không khớp; viết lại ở dạng dựng sẵn NFC.
    const [hanviet, meaning] = entry.map((value) => (typeof value === 'string' ? value.trim().normalize('NFC') : ''));
    if (!meaning) return [];
    const set = { meaning };
    if (hanviet && hanviet !== item.hanviet) set.hanviet = hanviet;
    return [{ id: item._id, character: item.character, set }];
  });
