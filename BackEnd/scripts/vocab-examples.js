/**
 * Câu ví dụ cho từ vựng — phần thuần của `import-vocab-examples.js`.
 *
 * Hai nguồn, cùng khoá `từ|cách đọc` (không dùng `_id` để file dữ liệu dùng
 * được cho mọi DB dựng từ cùng bộ seed):
 * - `data/content/vocab-examples-authored.json`: câu soạn cho từ N5–N4 không có
 *   câu phù hợp trong Tatoeba — ưu tiên, vì viết đúng nghĩa trong giáo trình.
 * - `data/content/vocab-examples-tatoeba.json`: cặp câu Nhật–Việt của Tatoeba
 *   (CC BY 2.0 FR), ghép theo mặt chữ.
 */

export const vocabularyKey = (word) => `${word.word}|${word.hiragana}`;

const clean = (examples) =>
  (Array.isArray(examples) ? examples : [])
    .filter((example) => example?.sentence?.trim() && example?.meaning?.trim())
    .map((example) => ({ sentence: example.sentence.trim(), meaning: example.meaning.trim() }));

/**
 * Từ nào chưa có câu ví dụ thì nhận câu từ nguồn soạn tay, không có thì từ
 * Tatoeba. Từ đã có ví dụ (kể cả do quản trị viên nhập) giữ nguyên.
 *
 * @returns `[{ id, word, examples, source }]`
 */
export const planVocabularyExamples = ({ vocabularies, authored = {}, tatoeba = {} }) => {
  const updates = [];
  for (const word of vocabularies) {
    if (clean(word.examples).length > 0) continue;
    const key = vocabularyKey(word);
    const own = clean(authored[key]);
    const shared = clean(tatoeba[key]);
    const examples = own.length > 0 ? own : shared;
    if (examples.length === 0) continue;
    updates.push({ id: word._id, word: word.word, examples, source: own.length > 0 ? 'authored' : 'tatoeba' });
  }
  return updates;
};
