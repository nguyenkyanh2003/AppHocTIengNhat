import { normalizeJapanese, normalizeVietnamese, reviewRows } from './vocabulary-import.review.js';
import { tagKey } from './vocabulary-tags.review.js';

/**
 * Sửa kho từ vựng theo một file đã soát tay (`data/vocabulary-fixes.json`).
 *
 * Các dòng công cụ nhập từ chối (ô có nhiều dạng viết, cách đọc lẫn chữ Hán,
 * gạch đầu dòng bị đọc thành chữ 一, nghĩa mới của một từ đã có...) không tự
 * sửa được: mỗi dòng cần một quyết định của người. File sửa ghi lại đúng quyết
 * định đó, kèm `source` trỏ về dòng gốc, và module này kiểm file — hàm thuần,
 * không đụng DB, giống `vocabulary-import.review.js`. Mọi dòng đã được ghi vào DB;
 * file giữ lại làm căn cứ cho các sửa đổi so với giáo trình gốc.
 *
 * Bảy loại sửa:
 * - `add`: thêm một từ chưa có. Chuẩn hoá bằng **đúng** luật của công cụ nhập,
 *   để khoá `(word, hiragana)` khớp với các từ đã nhập trước đó.
 * - `set-meaning`: thay nghĩa của một từ đã có, chỉ khi nghĩa trong DB đúng là
 *   nghĩa cũ đã soát (`from`) — ai đó sửa tay sau lúc soát thì không ghi đè.
 * - `set-hanviet`: như `set-meaning` cho âm Hán Việt. `from` trống là điền chỗ
 *   còn thiếu; `to` trống là bỏ trường (từ viết toàn kana bị ghi nhầm âm).
 * - `rename`: sửa khoá của một từ đã có **tại chỗ**, giữ `_id` để tiến độ ôn
 *   tập và liên kết bài học bám theo. Kèm nghĩa và Hán Việt mới khi tách một ô
 *   nhiều dạng viết đã lỡ vào DB (dạng còn lại là dòng `add`).
 * - `remove`: xoá một bản sao không ai trỏ tới, chỉ khi bản giữ lại (`keep`)
 *   còn trong DB — không bao giờ xoá bản ghi cuối cùng của một từ.
 * - `merge`: như `remove` nhưng bản sao **đang được dùng** (bài học, tiến độ,
 *   thẻ ôn, sổ tay): chuyển mọi chỗ trỏ tới nó sang bản giữ lại (`into`) rồi mới
 *   xoá.
 * - `skip`: dòng gốc không cần ghi gì (từ đã có); vẫn ghi lại lý do, và kiểm
 *   rằng từ được viện dẫn thật sự có trong DB.
 */

export const FIX_ACTIONS = Object.freeze(['add', 'set-meaning', 'set-hanviet', 'rename', 'remove', 'merge', 'skip']);

const describe = ({ word, hiragana }) => `${word} (${hiragana})`;

const normalizeKey = (value) => ({
  word: normalizeJapanese(value?.word),
  hiragana: normalizeJapanese(value?.hiragana),
});

const requireKey = (key, label, messages) => {
  if (!key.word || !key.hiragana) messages.push(`Thiếu từ hoặc cách đọc ở ${label}.`);
};

/** Dòng thêm đi qua `reviewRows` của công cụ nhập, nên cùng luật chuẩn hoá và kiểm kana. */
const reviewAdd = (fix, messages) => {
  const { accepted, errors } = reviewRows([{
    TuVung: fix.word,
    Hiragana: fix.hiragana,
    NghiaTV: fix.meaning,
    HanViet: fix.hanviet,
    CapDo: fix.level,
    BaiHoc: fix.source_lesson,
  }]);
  errors.forEach((error) => messages.push(error.message));
  const row = accepted[0];
  if (!row) return null;
  if (!row.level) {
    messages.push('Thiếu cấp độ.');
    return null;
  }

  const added = {
    source: fix.source,
    action: 'add',
    word: row.word,
    hiragana: row.hiragana,
    meaning: row.meaning,
    level: row.level,
  };
  if (row.hanviet) added.hanviet = row.hanviet;
  if (row.lessonTitle) added.source_lesson = row.lessonTitle;
  if (row.verb_group) added.verb_group = row.verb_group;
  return added;
};

const reviewSetMeaning = (fix, messages) => {
  const key = normalizeKey(fix);
  requireKey(key, 'từ cần sửa nghĩa', messages);
  const from = normalizeVietnamese(fix.from);
  const to = normalizeVietnamese(fix.to);
  if (!from) messages.push('Thiếu nghĩa cũ (`from`) để đối chiếu.');
  if (!to) messages.push('Thiếu nghĩa mới (`to`).');
  if (from && from === to) messages.push('Nghĩa mới giống hệt nghĩa cũ.');
  return { source: fix.source, action: 'set-meaning', ...key, from, to };
};

const reviewSetHanviet = (fix, messages) => {
  const key = normalizeKey(fix);
  requireKey(key, 'từ cần sửa Hán Việt', messages);
  const from = normalizeVietnamese(fix.from);
  const to = normalizeVietnamese(fix.to);
  if (from === to) messages.push('Hán Việt mới giống hệt bản cũ.');
  return { source: fix.source, action: 'set-hanviet', ...key, from, to };
};

/**
 * Khoá mới phải đúng là khoá công cụ nhập tạo ra từ chính nó, để bản xuất
 * `data/vocabulary/*.csv` nhập lại ra đúng từ này chứ không bị từ chối.
 */
const requireImportable = (key, messages) => {
  const { accepted, errors } = reviewRows([{ TuVung: key.word, Hiragana: key.hiragana, NghiaTV: '-' }]);
  errors.forEach((error) => messages.push(error.message));
  const row = accepted[0];
  if (row && tagKey(row) !== tagKey(key)) {
    messages.push(`Công cụ nhập sẽ đọc khoá mới thành ${describe(row)}.`);
  }
};

/**
 * `to.meaning`/`to.hanviet` dùng khi tách một ô nhiều dạng viết đã lỡ vào DB
 * (`暑い、熱い` → `暑い`, dạng còn lại là một dòng `add`): dạng giữ `_id` cần
 * nghĩa riêng của nó. Đổi nghĩa phải kèm nghĩa cũ (`from.meaning`), như `set-meaning`.
 */
const reviewRename = (fix, messages) => {
  const from = normalizeKey(fix.from);
  const to = normalizeKey(fix.to);
  requireKey(from, '`from`', messages);
  requireKey(to, '`to`', messages);
  if (from.word && tagKey(from) === tagKey(to)) messages.push('Khoá mới giống hệt khoá cũ.');
  if (to.word && to.hiragana) requireImportable(to, messages);

  const oldMeaning = normalizeVietnamese(fix.from?.meaning);
  const meaning = normalizeVietnamese(fix.to?.meaning);
  const hanviet = normalizeVietnamese(fix.to?.hanviet);
  if (meaning && !oldMeaning) messages.push('Đổi nghĩa phải kèm nghĩa cũ (`from.meaning`) để đối chiếu.');
  if (oldMeaning && !meaning) messages.push('Có nghĩa cũ nhưng thiếu nghĩa mới (`to.meaning`).');

  return {
    source: fix.source,
    action: 'rename',
    from: oldMeaning ? { ...from, meaning: oldMeaning } : from,
    to: { ...to, ...(meaning && { meaning }), ...(hanviet && { hanviet }) },
  };
};

/**
 * Dòng bỏ một bản sao (`remove`, `merge`): khoá bản sao, nghĩa hiện tại để đối
 * chiếu trước khi xoá, khoá bản giữ lại ở trường `targetField` và lý do.
 */
const reviewDuplicate = (targetField) => (fix, messages) => {
  const key = normalizeKey(fix);
  const target = normalizeKey(fix[targetField]);
  requireKey(key, 'bản sao', messages);
  requireKey(target, `\`${targetField}\` (bản giữ lại)`, messages);
  if (key.word && tagKey(key) === tagKey(target)) messages.push('Bản giữ lại không được là chính bản sao.');
  const meaning = normalizeVietnamese(fix.meaning);
  if (!meaning) messages.push('Thiếu nghĩa hiện tại (`meaning`) để đối chiếu trước khi xoá.');
  const reason = normalizeVietnamese(fix.reason);
  if (!reason) messages.push('Bỏ bản sao phải ghi lý do.');
  return { source: fix.source, action: fix.action, ...key, meaning, [targetField]: target, reason };
};

const reviewSkip = (fix, messages) => {
  const key = normalizeKey(fix);
  requireKey(key, 'từ đã có', messages);
  const reason = normalizeVietnamese(fix.reason);
  if (!reason) messages.push('Bỏ qua phải ghi lý do.');
  return { source: fix.source, action: 'skip', ...key, reason };
};

const REVIEWERS = Object.freeze({
  add: reviewAdd,
  'set-meaning': reviewSetMeaning,
  'set-hanviet': reviewSetHanviet,
  rename: reviewRename,
  remove: reviewDuplicate('keep'),
  merge: reviewDuplicate('into'),
  skip: reviewSkip,
});

/**
 * Khoá mà một dòng sửa **tạo ra hoặc đụng tới**, để bắt hai dòng giẫm lên
 * nhau. Kế hoạch được tính trên ảnh chụp DB trước khi ghi, nên hai dòng cùng
 * khoá sẽ cho kết quả phụ thuộc thứ tự — chặn ngay từ file.
 */
const keysOf = (fix) => {
  if (fix.action === 'rename') return [fix.from, fix.to];
  return [fix];
};

/** Loại sửa giữ nguyên khoá và sự tồn tại của từ, kèm trường nó ghi (`skip` không ghi gì). */
const KEEPS_KEY = Object.freeze({ skip: null, 'set-meaning': 'meaning', 'set-hanviet': 'hanviet' });

/**
 * Hai dòng được cùng chạm một khoá khi không dòng nào làm từ đó đổi khoá, biến
 * mất hay mới xuất hiện, và không cùng ghi một trường: `skip` chỉ khẳng định từ
 * đang có, nên đi cùng `skip` khác (nhiều dòng gốc trùng một từ) hay một dòng
 * sửa trường; sửa nghĩa và sửa Hán Việt của cùng một từ cũng không giẫm nhau.
 */
const canShareKey = (first, second) => {
  if (!Object.hasOwn(KEEPS_KEY, first.action) || !Object.hasOwn(KEEPS_KEY, second.action)) return false;
  const [one, other] = [KEEPS_KEY[first.action], KEEPS_KEY[second.action]];
  return one === null || other === null || one !== other;
};

/**
 * Kiểm cả file, trả `{ accepted, errors }`. **Không ném**: báo đủ mọi dòng sai
 * kèm `source`, để người sửa file biết sửa dòng nào.
 */
export const reviewFixes = (fixes) => {
  if (!Array.isArray(fixes)) {
    return { accepted: [], errors: [{ index: -1, source: null, messages: ['File sửa phải là một mảng JSON.'] }] };
  }

  const accepted = [];
  const errors = [];
  const claimed = new Map();

  fixes.forEach((fix, index) => {
    const messages = [];
    const source = typeof fix?.source === 'string' ? fix.source.trim() : '';
    if (!source) messages.push('Thiếu `source` (dòng gốc hoặc lý do sửa).');

    const review = REVIEWERS[fix?.action];
    if (!review) {
      messages.push(`Loại sửa không hợp lệ: ${fix?.action}. Chỉ nhận ${FIX_ACTIONS.join(', ')}.`);
    }
    const normalized = review ? review({ ...fix, source }, messages) : null;

    if (normalized && messages.length === 0) {
      for (const key of keysOf(normalized)) {
        const owner = (claimed.get(tagKey(key)) ?? []).find((other) => !canShareKey(other, normalized));
        if (owner) messages.push(`Trùng khoá ${describe(key)} với dòng ${owner.source}.`);
      }
    }

    if (messages.length > 0) {
      errors.push({ index, source: source || null, messages });
      return;
    }
    keysOf(normalized).forEach((key) => {
      claimed.set(tagKey(key), [...(claimed.get(tagKey(key)) ?? []), normalized]);
    });
    accepted.push(normalized);
  });

  return { accepted, errors };
};
