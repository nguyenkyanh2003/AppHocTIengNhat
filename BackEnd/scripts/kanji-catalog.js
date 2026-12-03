/**
 * Ghép kho Kanji JLPT N5–N1 từ dữ liệu mở — phần thuần của
 * `import-kanji-catalog.js`, không đụng mạng hay DB để test được.
 *
 * Nguồn:
 * - KANJIDIC2 (EDRDG, https://www.edrdg.org/wiki/index.php/KANJIDIC_Project):
 *   âm On/Kun, âm Hán Việt (`r_type="vietnam"`), nghĩa tiếng Anh, số nét, độ
 *   phổ biến và bộ thủ Khang Hy. Dùng theo giấy phép EDRDG, ghi nguồn.
 * - Cấp JLPT mới (N5–N1) theo danh sách của Jonathan Waller (tanos.co.uk), lấy
 *   qua trường `jlpt_new` của kanji-data (github.com/davidluzgouveia/kanji-data).
 *   Chỉ dùng trường này; các trường WaniKani trong file đó không được dùng.
 * - `data/kanji-vi-n5-n4.json`: âm Hán Việt thông dụng và nghĩa tiếng Việt soạn
 *   tay cho N5–N4.
 * - Từ ví dụ lấy từ chính kho từ vựng của app (đã có nghĩa tiếng Việt).
 */

export const LEVELS = ['N5', 'N4', 'N3', 'N2', 'N1'];

/** Commit kanji-data được ghim, để chạy lại script ra đúng cấp JLPT cũ. */
export const KANJI_DATA_COMMIT = '00fd7079c3890f430759536f91aa5e854ec0ca4f';
export const KANJI_DATA_URL = `https://cdn.jsdelivr.net/gh/davidluzgouveia/kanji-data@${KANJI_DATA_COMMIT}/kanji.json`;
export const KANJIDIC2_URL = 'http://www.edrdg.org/kanjidic/kanjidic2.xml.gz';

const MAX_ONYOMI = 4;
const MAX_KUNYOMI = 6;
const MAX_EXAMPLES = 3;

const decode = (text) =>
  text.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'");

const all = (block, pattern) => [...block.matchAll(pattern)].map((match) => decode(match[1].trim()));

const firstNumber = (block, pattern) => {
  const match = pattern.exec(block);
  return match ? Number(match[1]) : null;
};

/**
 * Các mục của KANJIDIC2, chỉ những chữ có trong [wanted] (để khỏi giữ 13.000
 * chữ trong bộ nhớ). Mỗi mục: chữ, bộ thủ, số nét, độ phổ biến, âm On/Kun,
 * các âm Hán Việt và nghĩa tiếng Anh.
 */
export const parseKanjidic = (xml, wanted) => {
  const entries = new Map();
  for (const match of xml.matchAll(/<character>([\s\S]*?)<\/character>/g)) {
    const block = match[1];
    const literal = /<literal>(.*?)<\/literal>/.exec(block)?.[1];
    if (!literal || (wanted && !wanted.has(literal))) continue;
    entries.set(literal, {
      character: literal,
      radical: firstNumber(block, /<rad_value rad_type="classical">(\d+)</),
      strokeCount: firstNumber(block, /<stroke_count>(\d+)</),
      frequency: firstNumber(block, /<freq>(\d+)</),
      hanviet: all(block, /<reading r_type="vietnam">([^<]+)</g),
      onyomi: all(block, /<reading r_type="ja_on">([^<]+)</g),
      kunyomi: all(block, /<reading r_type="ja_kun">([^<]+)</g),
      meaningsEn: all(block, /<meaning>([^<]+)</g),
    });
  }
  return entries;
};

/** `{ "学": { "jlpt_new": 5, ... } }` → Map("学" → "N5"); chữ ngoài JLPT bị bỏ. */
export const jlptLevelsOf = (kanjiData) => {
  const levels = new Map();
  for (const [character, entry] of Object.entries(kanjiData)) {
    const level = entry?.jlpt_new;
    if (Number.isInteger(level) && level >= 1 && level <= 5) levels.set(character, `N${level}`);
  }
  return levels;
};

/**
 * Thêm các chữ đã có trong kho mà danh sách JLPT bỏ sót (kanji-data không ghi
 * cấp cho 分) theo cấp đang lưu, để chúng vẫn được điền trường thiếu như bộ thủ.
 * Các chữ này đã có nên chỉ được cập nhật, không bao giờ thêm trùng.
 */
export const withStoredLevels = (levels, existing, wanted = LEVELS) => {
  const merged = new Map(levels);
  for (const doc of existing) {
    if (!merged.has(doc.character) && wanted.includes(doc.level)) merged.set(doc.character, doc.level);
  }
  return merged;
};

const capitalize = (text) => (text ? text[0].toLocaleUpperCase('vi') + text.slice(1) : text);

/**
 * Tới 3 từ trong kho từ vựng có chứa [character]: ưu tiên từ cùng cấp hoặc dễ
 * hơn chữ đó, rồi từ ngắn (thường là từ cơ bản nhất), bỏ từ trùng.
 */
export const pickExamples = (character, level, vocabularies) => {
  // N5 = 0 … N1 = 4; từ không ghi cấp coi như khó nhất.
  const rank = (value) => (LEVELS.includes(value) ? LEVELS.indexOf(value) : LEVELS.length);
  const own = rank(level);
  // Cùng cấp trước, rồi dễ hơn dần; từ khó hơn chữ thì xếp cuối.
  const distance = (wordLevel) => (rank(wordLevel) <= own ? own - rank(wordLevel) : 10 + rank(wordLevel) - own);
  const seen = new Set();
  return vocabularies
    .filter((word) => word.word?.includes(character) && word.hiragana && word.meaning)
    .map((word) => ({ word, distance: distance(word.level) }))
    .sort((a, b) => a.distance - b.distance || a.word.word.length - b.word.word.length)
    .map(({ word }) => ({ word: word.word, hiragana: word.hiragana, meaning: word.meaning }))
    .filter((example) => !seen.has(example.word) && seen.add(example.word))
    .slice(0, MAX_EXAMPLES);
};

/**
 * Document Kanji đầy đủ cho một chữ mới. [vietnamese] là `[hanviet, nghĩa]` soạn
 * tay (N5–N4); không có thì lấy âm Hán Việt đầu tiên của KANJIDIC2 và để nghĩa
 * tiếng Việt trống (app hiện nghĩa tiếng Anh).
 */
export const buildKanjiDocument = (entry, { level, vietnamese, examples = [], strokeSvg = null }) => ({
  character: entry.character,
  hanviet: vietnamese?.[0] ?? (capitalize(entry.hanviet[0]) || undefined),
  meaning: vietnamese?.[1] || undefined,
  meaning_en: entry.meaningsEn.slice(0, 4).join('; ') || undefined,
  onyomi: entry.onyomi.slice(0, MAX_ONYOMI),
  kunyomi: entry.kunyomi.slice(0, MAX_KUNYOMI),
  level,
  radical: entry.radical ?? undefined,
  stroke_count: entry.strokeCount ?? undefined,
  frequency: entry.frequency ?? undefined,
  examples,
  ...(strokeSvg && { stroke_order_svg: strokeSvg }),
});

const isEmpty = (value) => value === undefined || value === null || value === '' || (Array.isArray(value) && value.length === 0);

/** Các trường chữ đã có trong kho còn thiếu mà nguồn có — chỉ điền, không ghi đè. */
export const missingFields = (existing, fresh) => {
  const set = {};
  for (const field of ['hanviet', 'meaning', 'meaning_en', 'radical', 'stroke_count', 'frequency', 'examples', 'stroke_order_svg', 'level']) {
    if (isEmpty(existing[field]) && !isEmpty(fresh[field])) set[field] = fresh[field];
  }
  return set;
};

/**
 * Kế hoạch nhập: chữ mới thì thêm, chữ đã có thì chỉ điền trường thiếu. Chữ
 * mới xếp theo cấp (N5 trước) rồi độ phổ biến, vì danh sách Kanji của app hiện
 * theo thứ tự nhập kho — người học gặp chữ hay dùng trước.
 */
export const planCatalog = ({ entries, levels, vietnamese = {}, vocabularies = [], existing = [], strokes = new Map() }) => {
  const byCharacter = new Map(existing.map((doc) => [doc.character, doc]));
  const inserts = [];
  const updates = [];

  for (const [character, level] of levels) {
    const entry = entries.get(character);
    if (!entry) continue;
    const fresh = buildKanjiDocument(entry, {
      level,
      vietnamese: vietnamese[character],
      examples: pickExamples(character, level, vocabularies),
      strokeSvg: strokes.get(character),
    });
    const current = byCharacter.get(character);
    if (!current) {
      inserts.push(fresh);
      continue;
    }
    const set = missingFields(current, fresh);
    if (Object.keys(set).length > 0) updates.push({ id: current._id, character, set });
  }

  const order = (doc) => LEVELS.indexOf(doc.level) * 100000 + (doc.frequency ?? 99999);
  inserts.sort((a, b) => order(a) - order(b));
  return { inserts, updates };
};
