/**
 * Kiểm và chuẩn hoá dữ liệu từ vựng **trước khi** chạm tới cơ sở dữ liệu.
 *
 * Hàm thuần, không đụng DB, không đọc file — nhận mảng dòng thô (đã đọc từ
 * CSV/Excel) và trả về một bản báo cáo: dòng nào ghi được, dòng nào sai và sai
 * ở đâu.
 *
 * Hai điều công cụ nhập cũ làm sai mà file này tồn tại để sửa:
 *
 * 1. **Bỏ qua im lặng.** `toVocabularyRows` lọc bỏ dòng thiếu cột bằng
 *    `.filter(...)`. Nhập 500 dòng, 40 dòng biến mất, không ai biết dòng nào —
 *    và người soạn đinh ninh dữ liệu đã vào đủ.
 * 2. **Không chuẩn hoá.** `ＡＢＣ`, `ｶﾞｸｾｲ`, `　学生　` là ba cách viết của
 *    những thứ vốn phải bằng nhau. Không chuẩn hoá thì unique index
 *    `(word, hiragana)` vô dụng: cơ sở dữ liệu thấy chúng khác nhau.
 */

/** Các cấp độ JLPT hợp lệ, khớp ENUM `vocabularies.level` trong `db/schema.sql`. */
const LEVELS = new Set(['N5', 'N4', 'N3', 'N2', 'N1']);

/**
 * Tên cột chấp nhận được cho từng field, viết ở dạng đã rút gọn.
 *
 * Nhận nhiều cách gọi là có chủ đích: file thật đến từ nhiều nguồn (người
 * soạn tay, bản xuất từ web, file mẫu cũ). Bắt người dùng đổi header cho khớp
 * trước khi nhập được là cách chắc chắn nhất để họ sửa tay và sửa sai.
 */
const HEADER_ALIASES = Object.freeze({
  word: ['tuvung', 'tu', 'word', 'kanji', 'tuvungtiengnhat', 'matchu'],
  hiragana: ['hiragana', 'kana', 'cachdoc', 'doc', 'reading', 'phienam', 'yomikata'],
  meaning: ['nghiatv', 'nghia', 'nghiatiengviet', 'nghiatuvung', 'nghiatu', 'nghiacuatu', 'meaning', 'ynghia', 'dichnghia'],
  hanviet: ['hanviet', 'amhanviet', 'amhan', 'sinoviet', 'hantu', 'hanty'],
  level: ['capdo', 'level', 'trinhdo', 'jlpt'],
  usage_context: ['tinhhuong', 'usagecontext', 'ngucanh', 'context', 'chude'],
  lesson: ['baihoc', 'lesson', 'bai', 'unit'],
  example_sentence: ['vidu', 'cauvidu', 'example', 'examplesentence'],
  example_meaning: ['nghiavidu', 'examplemeaning', 'dichvidu'],
});

const REQUIRED_FIELDS = ['word', 'hiragana', 'meaning'];

/**
 * Rút gọn một tên cột về dạng so khớp được: bỏ dấu tiếng Việt, bỏ mọi thứ
 * không phải chữ và số, hạ chữ thường. Nhờ vậy "Từ vựng", "TU_VUNG" và
 * "tuvung" đều về cùng một chuỗi.
 */
const headerKey = (text) =>
  String(text ?? '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'D')
    .toLowerCase()
    .replace(/[^a-z0-9]/g, '');

/**
 * Ghép danh sách header của file với các field trong DB.
 *
 * Trả về chỉ số cột của từng field, cộng `missing` liệt kê field bắt buộc
 * không tìm thấy. Thiếu cột là lỗi của **cả file**, không phải của từng dòng —
 * báo một lần rồi dừng, thay vì in ra 500 dòng lỗi giống hệt nhau.
 */
export const mapHeaders = (headers) => {
  const mapped = { missing: [] };
  // Mỗi header cho ra nhiều khoá ứng viên: nguyên chuỗi, và phần trước dấu
  // ngoặc. File thật hay ghi "Kanji (Chữ Hán)" hay "Nghĩa (Tiếng Việt)" —
  // khớp cả phần trước ngoặc thì khỏi phải liệt kê vô hạn biến thể.
  const candidates = (headers ?? []).map((header) => {
    const text = String(header ?? '');
    const beforeBracket = text.split(/[([（]/)[0];
    return new Set([headerKey(text), headerKey(beforeBracket)].filter(Boolean));
  });

  for (const [field, aliases] of Object.entries(HEADER_ALIASES)) {
    const index = candidates.findIndex((keys) => aliases.some((alias) => keys.has(alias)));
    if (index >= 0) mapped[field] = index;
  }

  mapped.missing = REQUIRED_FIELDS.filter((field) => mapped[field] === undefined);
  return mapped;
};

/**
 * Chuẩn hoá chữ Nhật: NFKC rồi bỏ mọi khoảng trắng.
 *
 * NFKC gộp các biến thể tương thích về một dạng — nửa-độ-rộng `ｶﾞ` thành `ガ`,
 * đầy-độ-rộng `Ａ` thành `A`. Bỏ khoảng trắng (kể cả U+3000 của tiếng Nhật) vì
 * trong một *từ* thì khoảng trắng luôn là rác định dạng, không mang nghĩa.
 */
export const normalizeJapanese = (text) =>
  String(text ?? '')
    .normalize('NFKC')
    .replace(/\s+/gu, '');

/**
 * Chuẩn hoá tiếng Việt: NFC, gộp khoảng trắng thừa, cắt hai đầu.
 *
 * NFC chứ không NFKC: dấu tiếng Việt có hai cách mã hoá (tổ hợp và dựng sẵn)
 * trông y hệt nhau nhưng khác byte, nên rà trùng sẽ trượt. Khoảng trắng **giữ
 * lại** vì nghĩa là một cụm từ nhiều chữ, không phải một token.
 */
export const normalizeVietnamese = (text) =>
  String(text ?? '')
    .normalize('NFC')
    .replace(/\s+/gu, ' ')
    .trim();

/**
 * Kana (hiragana, katakana, dấu trường âm, lặp âm) — không có chữ Hán, không
 * có chữ Latin.
 *
 * Katakana được chấp nhận chứ không phải chỉ hiragana: rất nhiều từ N5 là từ
 * mượn (コーヒー, テレビ) và cột "cách đọc" của mọi file thật đều ghi katakana
 * cho đúng những từ đó.
 */
const KANA_ONLY = /^[ぁ-ゟ゠-ヿー々〻]+$/u;

/**
 * Kana có thể xen chữ Latin viết hoa ở đầu — từ mượn kiểu `Uターン` (U-turn),
 * `Tシャツ` (áo phông): chữ cái đóng vai trò hình dạng, không phải romaji.
 *
 * Giới hạn 1–2 chữ **viết hoa** ở đầu, phần còn lại vẫn phải là kana thuần —
 * để không nới luật đủ rộng cho romaji thật lọt qua (`gakusei` không có ký
 * tự kana nào nên vẫn bị chặn đúng).
 */
const LATIN_LOANWORD = /^[A-Z]{1,2}[ぁ-ゟ゠-ヿー々〻]+$/;

/**
 * Dấu ngăn giữa nhiều cách viết trong cùng một ô: `見ます、診ます`,
 * `周り/回り`, `済ませる／済ます` (cùng nghĩa "gạch chéo", một file dùng ASCII
 * một file dùng toàn độ rộng — chấp nhận cả hai chứ không đoán file nào
 * "đúng").
 *
 * Nhận cả dấu gạch chéo tưởng như mâu thuẫn với `4分の1（1/4）` (phân số, một
 * từ duy nhất) — nhưng không mâu thuẫn trong thực tế, vì kiểm tra này luôn
 * chạy **sau** `stripBrackets`: gạch chéo của phân số nằm trong ngoặc nên đã
 * bị cắt trước khi biểu thức này kịp nhìn thấy.
 */
const MULTI_FORM = /[、,／/]/u;

/** Bỏ phần trong ngoặc để dấu phẩy nằm bên trong không bị coi là dấu ngăn. */
const stripBrackets = (text) =>
  text.replace(/[(（][^)）]*[)）]/gu, '').replace(/\[[^\]]*\]/gu, '');

/** Số dấu ・ ngoài ngoặc. */
const middleDots = (text) => (stripBrackets(text).match(/・/gu) ?? []).length;

/** `(I)`, `(II)`, `(III)` — cách Minna no Nihongo đánh số nhóm động từ. */
const VERB_GROUP = /[(（]\s*(I{1,3})\s*[)）]/;

/**
 * Bỏ phần chú thích khỏi cách đọc để còn lại đúng phần **đọc được**.
 *
 * Dữ liệu giáo trình thật mang theo nhiều ký hiệu có nghĩa: `[な]` đánh dấu
 * tính từ đuôi na, `[お]` đánh dấu tiếp đầu ngữ lịch sự tuỳ chọn, `~` đánh dấu
 * chỗ ghép thêm, `(電話を~)` gợi ý cách kết hợp, và dấu câu cho các mẫu câu
 * chào hỏi. Chúng **không phải lỗi nhập liệu** — nhưng cũng không phải cách
 * đọc, nên phải gỡ ra trước khi kiểm "có phải kana không".
 *
 * Nội dung trong ngoặc tròn và ngoặc vuông bị bỏ **cả cụm**: đó là chỗ chứa
 * gợi ý kết hợp, và nó có thể chứa chữ Hán một cách hợp lệ
 * (`かけます(電話を~)`), trong khi phần ngoài ngoặc thì tuyệt đối không.
 *
 * `「」` thì ngược lại — chỉ bỏ chính cặp dấu, giữ nội dung. Trong dữ liệu
 * giáo trình nó là dấu trích dẫn bọc quanh cả cụm (`「ともだちに~」`), nên bỏ
 * cả cụm sẽ không còn gì để kiểm và một cách đọc hợp lệ bị báo là rỗng.
 */
const readingCore = (text) =>
  text
    .replace(/[(（][^)）]*[)）]/gu, '')
    .replace(/\[[^\]]*\]/gu, '')
    .replace(/[「」『』]/gu, '')
    .replace(/[~～。、，,？?！!・….]/gu, '');

const readCell = (row, index) => {
  if (index === undefined || row === null || typeof row !== 'object') return '';
  const value = Array.isArray(row) ? row[index] : row[index];
  if (value === null || value === undefined) return '';
  if (typeof value === 'object') return '';
  return String(value);
};

/**
 * Đọc một dòng theo tên cột tiếng Việt mặc định (khi không truyền `columns`).
 *
 * Giữ đường này để các lời gọi cũ — và test dùng object có khoá `TuVung` —
 * vẫn chạy mà không phải dựng bảng chỉ số cột.
 */
const DEFAULT_KEYS = Object.freeze({
  word: 'TuVung',
  hiragana: 'Hiragana',
  meaning: 'NghiaTV',
  hanviet: 'HanViet',
  level: 'CapDo',
  usage_context: 'TinhHuong',
  lesson: 'BaiHoc',
  example_sentence: 'ViDu',
  example_meaning: 'NghiaViDu',
});

const valueOf = (row, field, columns) => {
  if (columns) return readCell(row, columns[field]);
  if (row === null || typeof row !== 'object') return '';
  const value = row[DEFAULT_KEYS[field]];
  if (value === null || value === undefined) return '';
  if (typeof value === 'object') return '';
  return String(value);
};

/**
 * Kiểm toàn bộ các dòng, trả về báo cáo đầy đủ.
 *
 * **Không bao giờ ném.** Một công cụ nhập ném giữa chừng để lại người dùng
 * không biết 499 dòng còn lại đúng hay sai; báo cáo đầy đủ mới là thứ dùng
 * được. Dữ liệu đầu vào có thể là bất cứ thứ gì Excel nhả ra, kể cả `null`.
 *
 * @param {Array} rawRows Dòng đã đọc từ file (không gồm dòng header).
 * @param {{level?: string, columns?: object, startLine?: number}} options
 *   `startLine` là số dòng của phần tử đầu tiên trong file gốc — mặc định 2 vì
 *   dòng 1 là header. Có nó thì thông báo lỗi chỉ đúng dòng người dùng thấy
 *   trong Excel.
 */
export const reviewRows = (rawRows, { level: defaultLevel = null, columns, startLine = 2 } = {}) => {
  const accepted = [];
  const errors = [];
  const seen = new Map();
  let skipped = 0;

  (rawRows ?? []).forEach((rawRow, index) => {
    const line = startLine + index;
    const fail = (field, message) => errors.push({ line, field, message });

    const rawWord = normalizeJapanese(valueOf(rawRow, 'word', columns));
    let hiragana = normalizeJapanese(valueOf(rawRow, 'hiragana', columns));
    const meaning = normalizeVietnamese(valueOf(rawRow, 'meaning', columns));

    // Dòng trắng hoàn toàn: Excel gần như luôn kéo theo vài dòng như vậy ở
    // cuối sheet. Đó không phải lỗi của người soạn nên không báo lỗi, nhưng
    // vẫn đếm để tổng số dòng khớp với file.
    if (!rawWord && !hiragana && !meaning) {
      skipped += 1;
      return;
    }

    // Nhiều từ tiếng Nhật vốn không có dạng chữ Hán. Khi đó một số giáo trình
    // (file N3) để cột cách đọc trống và ghi thẳng kana vào cột từ — 185/882
    // dòng của file đó rơi vào trường hợp này. Cách đọc lúc này chính là từ,
    // nên chỉ coi là thiếu khi **cả hai** cột đều không cho ra được kana.
    if (!hiragana) {
      const wordAsKana = stripBrackets(rawWord);
      if (wordAsKana && KANA_ONLY.test(readingCore(wordAsKana))) hiragana = wordAsKana;
    }

    let valid = true;
    if (!hiragana) (fail('hiragana', 'Cột cách đọc là bắt buộc.'), (valid = false));
    if (!meaning) (fail('meaning', 'Cột nghĩa tiếng Việt là bắt buộc.'), (valid = false));

    // Câu chào hỏi, mẫu nối câu của giáo trình (`いいえ、けっこうです`,
    // `~が、~`) là **một** mục học: viết toàn bằng kana và hai cột giống hệt
    // nhau, nên dấu 、 trong đó là dấu câu — không còn dạng viết nào khác để
    // tách. Chỉ dấu 、 được hiểu như vậy; dấu gạch chéo vẫn luôn là dấu ngăn.
    const isKanaPhrase =
      rawWord === hiragana &&
      !/[,／/]/u.test(stripBrackets(rawWord)) &&
      KANA_ONLY.test(readingCore(rawWord));

    // Cột từ mang nhiều dạng viết (`見ます、診ます`, `周り/回り`) nghĩa là
    // **nhiều từ khác nhau** dùng chung ô — ghi nguyên cụm thành một từ khoá
    // là dữ liệu sai, tự tách hộ thì gán nhầm nghĩa chung cho những từ vốn có
    // thể khác nghĩa. Báo để người soạn tự quyết, không đoán.
    //
    // Dấu ・ thì hai vai: ngăn các chữ Hán dùng chung một cách đọc
    // (`交じる・混じる` đọc まじる), hay nằm trong một cụm (`月・水・金` đọc
    // げっ・すい・きん, `スパイス・コーナー`). Cụm thì cột cách đọc lặp lại đủ
    // chừng ấy dấu ・; thiếu là các dạng viết đang dùng chung cách đọc.
    const wordHasMultiForm =
      !isKanaPhrase &&
      (MULTI_FORM.test(stripBrackets(rawWord)) || middleDots(rawWord) > middleDots(hiragana));
    if (wordHasMultiForm) {
      fail('word', 'Ô chứa nhiều dạng viết — tách thành từng dòng riêng.');
      valid = false;
    }

    // Cột cách đọc mang nhiều dạng trong khi cột từ chỉ có **một** dạng
    // (`行き違い` đọc được cả いきちがい lẫn ゆきちがい) là chuyện khác hẳn: đây
    // vẫn là một từ duy nhất, một nghĩa duy nhất, chỉ nhiều cách đọc — không
    // mơ hồ như trường hợp trên, nhưng vẫn cần tách thành nhiều dòng vì khoá
    // tự nhiên là `(word, hiragana)`. Thông báo phải nói đúng bản chất, kẻo
    // người sửa tưởng nhầm phải đi tra nghĩa riêng cho từng "từ" như ở trên.
    const hiraganaHasMultiForm =
      !isKanaPhrase && !wordHasMultiForm && MULTI_FORM.test(stripBrackets(hiragana));
    if (hiraganaHasMultiForm) {
      fail(
        'hiragana',
        'Từ có nhiều cách đọc — tách mỗi cách đọc thành một dòng riêng (cùng nghĩa).',
      );
      valid = false;
    }

    // Nhóm động từ nằm lẫn trong cột cách đọc ở giáo trình; tách ra thành dữ
    // liệu riêng rồi mới kiểm phần còn lại.
    const verbGroupMatch = VERB_GROUP.exec(hiragana);
    const verbGroup = verbGroupMatch ? verbGroupMatch[1].length : null;
    const reading = verbGroupMatch ? hiragana.replace(VERB_GROUP, '') : hiragana;

    const core = readingCore(reading);
    // `valid &&`: nếu ô đã bị báo "nhiều dạng viết"/"nhiều cách đọc" ở trên
    // thì nội dung của nó (vd `すませる／すます`) vốn không phải một cách đọc
    // đơn — kiểm kana ở đây chỉ tạo thêm một lỗi thứ hai nói cùng một sự thật
    // bằng lời khác, khiến người sửa file không rõ phải sửa theo lỗi nào.
    if (valid && reading && (!core || !(KANA_ONLY.test(core) || LATIN_LOANWORD.test(core)))) {
      fail('hiragana', 'Cách đọc phải viết bằng kana (hiragana hoặc katakana).');
      valid = false;
    }

    // Từ khoá phải là **chính cái từ**, không kèm chú thích.
    //
    // Cột chữ Hán của giáo trình mang theo cùng loại ký hiệu như cột cách đọc:
    // `遅れます[時間に~]` (gợi ý tân ngữ), `あげます(II)` (nhóm động từ),
    // `いい(よい)` (cách đọc khác). Giữ nguyên thì khoá tự nhiên hoá ra phụ
    // thuộc vào cách người soạn chú thích, và cùng một từ ở hai file sẽ thành
    // hai bản ghi. Chú thích không mất: nó vẫn nằm nguyên ở cột cách đọc.
    //
    // Gỡ xong mà rỗng thì **cách đọc chính là từ** — hoặc vì từ vốn không có
    // dạng chữ Hán (やります, ずいぶん: 297/1136 dòng của file N4), hoặc vì cả
    // ô chữ Hán chỉ chứa chú thích (`[子供が~]`, từ thật là います).
    const word = stripBrackets(rawWord) || core;

    const rawLevel = normalizeJapanese(valueOf(rawRow, 'level', columns)).toUpperCase();
    const rowLevel = rawLevel || defaultLevel;
    if (rowLevel && !LEVELS.has(rowLevel)) {
      fail('level', `Cấp độ "${rawLevel}" không thuộc N5–N1.`);
      valid = false;
    }

    if (!valid) return;

    // Rà trùng **sau** chuẩn hoá: `　学生` và `学生` là cùng một từ, bắt được
    // ở đây thì unique index dưới DB không phải làm trọng tài.
    const key = `${word}|${reading}`;
    const firstLine = seen.get(key);
    if (firstLine !== undefined) {
      fail('word', `Trùng với dòng ${firstLine} (cùng từ và cùng cách đọc).`);
      return;
    }
    seen.set(key, line);

    const sentence = normalizeJapanese(valueOf(rawRow, 'example_sentence', columns));
    const exampleMeaning = normalizeVietnamese(valueOf(rawRow, 'example_meaning', columns));
    // Câu ví dụ không có nghĩa vẫn được giữ: người soạn đã bỏ công nhập nó, và
    // nghĩa có thể bổ sung sau. Bỏ đi là mất dữ liệu.
    const examples = sentence ? [{ sentence, meaning: exampleMeaning || null }] : [];

    accepted.push({
      line,
      word,
      hiragana: reading,
      meaning,
      level: rowLevel,
      hanviet: normalizeVietnamese(valueOf(rawRow, 'hanviet', columns)) || null,
      verb_group: verbGroup,
      usage_context: normalizeVietnamese(valueOf(rawRow, 'usage_context', columns)) || null,
      lessonTitle: normalizeVietnamese(valueOf(rawRow, 'lesson', columns)) || null,
      examples,
    });
  });

  return { accepted, errors, skipped };
};

const isEmptyValue = (value) =>
  value === undefined || value === null || value === '' || (Array.isArray(value) && value.length === 0);

/** Ví dụ so theo câu và nghĩa: `_id` gắn sẵn trong ví dụ cũ không phải dữ liệu của file. */
const exampleText = (examples) =>
  examples.map(({ sentence, meaning }) => `${sentence ?? ''}|${meaning ?? ''}`).join('\n');

const displayValue = (field, value) =>
  field === 'examples' ? value.map((example) => example.sentence).join(' / ') : String(value);

/**
 * So một từ **đã có** trong DB với dữ liệu file, trả về trường cần ghi và xung đột.
 *
 * Ba tình huống khác hẳn nhau:
 * - Ô trong DB đang trống (kể cả danh sách ví dụ rỗng) → điền vào. Đây là
 *   **bổ sung**, luôn an toàn.
 * - Giá trị giống hệt → không làm gì, để nhập lại cùng một file báo "không đổi".
 * - Giá trị khác → **xung đột**, chỉ ghi khi `overwrite`. File N4 chứa 19 từ vốn
 *   là N5 được dạy lại với nghĩa mới (もう: "Đã, rồi" → "Không ~ nữa"); ghi đè
 *   lặng lẽ vừa hạ cấp độ xuống sai, vừa xoá mất nghĩa cũ — và không ai biết.
 */
export const planWordUpdate = (existing, incoming, { overwrite = false } = {}) => {
  const fields = {};
  const conflicts = [];
  for (const [field, value] of Object.entries(incoming)) {
    const current = existing[field];
    if (isEmptyValue(current)) {
      fields[field] = value;
      continue;
    }

    const same =
      field === 'examples'
        ? exampleText(current) === exampleText(value)
        : String(current) === String(value);
    if (same) continue;

    if (overwrite) fields[field] = value;
    else conflicts.push({ field, current: displayValue(field, current), incoming: displayValue(field, value) });
  }
  return { fields, conflicts };
};
