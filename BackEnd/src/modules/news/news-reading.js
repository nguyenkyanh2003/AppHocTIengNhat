/**
 * Chế độ đọc của một bài tin: tách bài thành khối (tiêu đề, đoạn, ảnh), cắt
 * chữ thành từ có trong từ điển của app để chạm tra nghĩa, và tính furigana
 * cho từ có chữ Hán.
 *
 * App không có bộ tách từ tiếng Nhật, nên cắt theo **khớp dài nhất** với từ
 * điển `Vocabulary`: ở mỗi vị trí lấy từ dài nhất có trong từ điển. Chỉ những
 * từ có chữ Hán hoặc katakana mới được khớp — từ toàn hiragana phần lớn là trợ
 * từ và đuôi ngữ pháp, khớp vào sẽ cắt vụn câu. Chữ Hán đứng lẻ không thuộc từ
 * nào thì vẫn chạm được để xem âm Hán Việt của chính chữ đó.
 *
 * Động từ đã chia (勉強します, 学びます) chỉ khớp được phần gốc có trong từ
 * điển; phần đuôi để nguyên — tra được nghĩa gốc là đủ cho người đọc.
 */

const BLOCK_PATTERN = /<(h[1-6]|p|li|blockquote)\b[^>]*>([\s\S]*?)<\/\1>|<img\b[^>]*?\bsrc=["']([^"']+)["'][^>]*>/gi;

const ENTITIES = { '&nbsp;': ' ', '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'" };

const KANJI = /[㐀-䶿一-鿿豈-﫿々]/u;
const KATAKANA = /[゠-ヿ]/u;
const KANA = /^[぀-ヿ]$/u;

/** Độ dài tối đa của một từ được thử khớp. */
export const MAX_WORD_LENGTH = 12;

const toText = (html) =>
  html
    .replace(/<br\s*\/?>/gi, '\n')
    .replace(/<[^>]+>/g, '')
    .replace(/&(nbsp|amp|lt|gt|quot|#39);/g, (entity) => ENTITIES[entity])
    .replace(/\s+/g, ' ')
    .trim();

/**
 * Khối nội dung theo đúng thứ tự trong HTML: `{ type: 'heading', level, text }`,
 * `{ type: 'paragraph', text }`, `{ type: 'image', src }`. HTML không có thẻ
 * khối nào thì cả bài là các đoạn cắt theo dòng.
 */
export const htmlToBlocks = (html = '') => {
  const blocks = [];
  for (const [, tag, inner, src] of html.matchAll(BLOCK_PATTERN)) {
    if (src) {
      blocks.push({ type: 'image', src });
      continue;
    }
    const text = toText(inner);
    if (!text) continue;
    const name = tag.toLowerCase();
    blocks.push(name.startsWith('h') ? { type: 'heading', level: Number(name[1]), text } : { type: 'paragraph', text });
  }
  if (blocks.length > 0) return blocks;

  return html
    .replace(/<br\s*\/?>/gi, '\n')
    .split(/\n+/)
    .map(toText)
    .filter(Boolean)
    .map((text) => ({ type: 'paragraph', text }));
};

const matchable = (word) => KANJI.test(word) || KATAKANA.test(word);

/**
 * Bỏ chú thích của giáo trình, chỉ giữ phần thật sự xuất hiện trong văn bản:
 * `[きょうしつを~]ひらきます` → `ひらきます`, `簡単「な」` → `簡単`, `お疲れ様でした。`
 * → `お疲れ様でした`. Kho vẫn giữ nguyên chú thích, vì thẻ ôn cần nó để dạy trợ
 * từ đi kèm và phân biệt hai nghĩa của cùng một từ.
 */
const withoutNotes = (text) =>
  (text ?? '')
    .replace(/\[[^\]]*\]|［[^］]*］|\([^)]*\)|（[^）]*）|「[^」]*」/gu, '')
    .replace(/[。.?？]+$/u, '')
    .trim();

/**
 * Mục từ điển với mặt chữ và cách đọc đã bỏ chú thích.
 *
 * `「お」話` bỏ ngoặc thì chỉ còn 話, và 話して sẽ bị in cách đọc はなし. Mặt chữ
 * còn đúng một ký tự thì giữ cả phần trong ngoặc: お話 / おはなし.
 *
 * Dấu `~` chỉ bỏ ở cách đọc. Mặt chữ còn `~` là phụ tố (`~円`, `~月`): để nguyên
 * thì không khớp vào đâu, còn bỏ đi thì 月 trong mọi bài sẽ mang cách đọc がつ.
 */
const plainEntry = (entry) => {
  const single = Array.from(withoutNotes(entry.word)).length === 1 && /「/u.test(entry.word);
  const plain = (text) => withoutNotes(single ? text?.replace(/[「」]/gu, '') : text);
  return { ...entry, word: plain(entry.word), hiragana: plain(entry.hiragana).replace(/[~〜～]/gu, '') };
};

/**
 * Từ điển để cắt chữ: `words` theo mặt chữ (một mặt chữ có thể có vài nghĩa,
 * giữ theo thứ tự truyền vào), `kanji` theo chữ.
 */
export const buildDictionary = ({ words = [], kanji = [] }) => {
  const byWord = new Map();
  let longest = 1;
  for (const entry of words.map(plainEntry)) {
    const { word } = entry;
    if (!matchable(word) || word.length > MAX_WORD_LENGTH) continue;
    if (!byWord.has(word)) byWord.set(word, []);
    byWord.get(word).push(entry);
    longest = Math.max(longest, word.length);
  }
  const byKanji = new Map();
  for (const entry of kanji) {
    if (entry.character) byKanji.set(entry.character, entry);
  }
  return { words: byWord, kanji: byKanji, longest };
};

const ONLY_KATAKANA = /^[゠-ヿ]+$/u;

/**
 * Từ toàn katakana chỉ khớp khi là trọn một cụm katakana: トーン nằm trong
 * マイルストーン không phải là từ "tone".
 */
const wholeKatakanaRun = (chars, index, length, candidate) =>
  !ONLY_KATAKANA.test(candidate) ||
  (!KATAKANA.test(chars[index - 1] ?? '') && !KATAKANA.test(chars[index + length] ?? ''));

/**
 * Từ một chữ Hán nằm sát chữ Hán khác là mảnh của một từ ghép từ điển chưa có:
 * cách đọc của nó lúc đứng riêng (体 からだ trong 体系) gần như chắc chắn sai,
 * nên để nó là chữ Hán đứng lẻ — tra được Hán Việt, không gắn furigana sai.
 */
const kanjiInsideCompound = (chars, index, length) =>
  length === 1 &&
  KANJI.test(chars[index]) &&
  (KANJI.test(chars[index - 1] ?? '') || KANJI.test(chars[index + 1] ?? ''));

/**
 * Cắt [text] thành đoạn: `{ text, word }` (mặt chữ có trong từ điển),
 * `{ text, kanji }` (chữ Hán lẻ có trong bảng chữ) hoặc `{ text }` (chữ thường,
 * các ký tự liền nhau gộp một đoạn).
 */
export const segmentText = (text, dictionary) => {
  const chars = Array.from(text);
  const segments = [];
  let plain = '';
  const flush = () => {
    if (plain) segments.push({ text: plain });
    plain = '';
  };

  for (let index = 0; index < chars.length; ) {
    let matched = null;
    for (let length = Math.min(dictionary.longest, chars.length - index); length >= 1; length -= 1) {
      const candidate = chars.slice(index, index + length).join('');
      if (
        dictionary.words.has(candidate) &&
        wholeKatakanaRun(chars, index, length, candidate) &&
        !kanjiInsideCompound(chars, index, length)
      ) {
        matched = candidate;
        break;
      }
    }
    if (matched) {
      flush();
      segments.push({ text: matched, word: matched });
      index += Array.from(matched).length;
      continue;
    }
    const char = chars[index];
    if (dictionary.kanji.has(char)) {
      flush();
      segments.push({ text: char, kanji: char });
    } else {
      plain += char;
    }
    index += 1;
  }
  flush();
  return segments;
};

const toHiragana = (char) => {
  const code = char.codePointAt(0);
  return code >= 0x30a1 && code <= 0x30f6 ? String.fromCodePoint(code - 0x60) : char;
};

/**
 * Furigana của một từ: phần kana trùng ở đầu và cuối mặt chữ với cách đọc thì
 * không ghi lại (始める / はじめる → 始 có はじ, める để trơn). Từ không có
 * chữ Hán thì không có furigana.
 */
export const rubyParts = (word, reading) => {
  if (!KANJI.test(word) || !reading) return [{ base: word }];
  const base = Array.from(word);
  const kana = Array.from(reading);

  let head = 0;
  while (head < base.length - 1 && head < kana.length && KANA.test(base[head]) && toHiragana(base[head]) === toHiragana(kana[head])) {
    head += 1;
  }
  let tail = 0;
  while (
    tail < base.length - head - 1 &&
    tail < kana.length - head - 1 &&
    KANA.test(base[base.length - 1 - tail]) &&
    toHiragana(base[base.length - 1 - tail]) === toHiragana(kana[kana.length - 1 - tail])
  ) {
    tail += 1;
  }

  const parts = [];
  if (head > 0) parts.push({ base: base.slice(0, head).join('') });
  parts.push({ base: base.slice(head, base.length - tail).join(''), ruby: kana.slice(head, kana.length - tail).join('') });
  if (tail > 0) parts.push({ base: base.slice(base.length - tail).join('') });
  return parts;
};

/** Nghĩa của một mặt chữ: tối đa [limit] mục, mục đầu là mục dùng cho furigana. */
const MEANINGS_PER_WORD = 3;

const toWord = (entries) => {
  const [first] = entries;
  return {
    id: String(first._id),
    word: first.word,
    reading: first.hiragana ?? '',
    hanviet: first.hanviet ?? null,
    level: first.level ?? null,
    meanings: entries.slice(0, MEANINGS_PER_WORD).map((entry) => ({ id: String(entry._id), meaning: entry.meaning })),
    ruby: rubyParts(first.word, first.hiragana),
  };
};

const toKanji = (entry) => ({
  character: entry.character,
  hanviet: entry.hanviet ?? null,
  meaning: entry.meaning ?? null,
});

/**
 * Cả bài ở chế độ đọc: tiêu đề và các khối đã cắt thành đoạn, cùng bảng tra
 * `words`/`kanji` chỉ gồm những mục bài thật sự dùng.
 */
export const buildReading = ({ title = '', html = '' }, dictionary) => {
  const usedWords = new Map();
  const usedKanji = new Map();
  const segment = (text) => {
    const segments = segmentText(text, dictionary);
    for (const piece of segments) {
      if (piece.word && !usedWords.has(piece.word)) usedWords.set(piece.word, toWord(dictionary.words.get(piece.word)));
      if (piece.kanji && !usedKanji.has(piece.kanji)) usedKanji.set(piece.kanji, toKanji(dictionary.kanji.get(piece.kanji)));
    }
    return segments;
  };

  const blocks = htmlToBlocks(html).map(({ text, ...block }) =>
    block.type === 'image' ? block : { ...block, segments: segment(text) },
  );
  return {
    title: segment(title),
    blocks,
    words: Object.fromEntries(usedWords),
    kanji: Object.fromEntries(usedKanji),
  };
};
