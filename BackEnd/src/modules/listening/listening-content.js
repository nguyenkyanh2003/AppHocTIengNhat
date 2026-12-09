import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

/**
 * Nội dung luyện nghe: âm thanh và lời thoại (聴解スクリプト) của giáo trình
 * 『いろどり 生活の日本語』 (国際交流基金), đã bóc sẵn thành
 * `data/listening/irodori.json` bằng `scripts/build-irodori-listening.py`.
 *
 * Nội dung cố định theo giáo trình nên đọc từ file một lần, không cần
 * collection. File âm thanh nằm ở `data/audio/` (không đưa vào git) và được
 * phục vụ tĩnh dưới `/media/listening/`.
 */
export const LISTENING_AUDIO_ROOT = fileURLToPath(new URL('../../../data/audio/', import.meta.url));
export const LISTENING_AUDIO_PREFIX = '/media/listening/';
const CONTENT_FILE = new URL('../../../data/listening/irodori.json', import.meta.url);

/** Ba quyển theo thứ tự học: 入門 (A1), 初級1 (A2), 初級2 (A2). */
export const BOOK_KEYS = Object.freeze(['starter', 'elementary1', 'elementary2']);
const BOOK_LETTER = Object.freeze({ starter: 'x', elementary1: 'y', elementary2: 'z' });

/** Mã bài nghe: chữ của quyển, số bài, số hoạt động — `x05-1` là 入門 bài 5, hoạt động 1. */
export const UNIT_ID_PATTERN = /^[xyz]\d{2}-\d{1,2}$/;
export const unitIdOf = (book, lesson, no) => `${BOOK_LETTER[book]}${String(lesson).padStart(2, '0')}-${no}`;

/**
 * Tách chuỗi có furigana `{魚|さかな}、好きですか` thành các phần
 * `[mặt chữ, cách đọc | null]`.
 */
export const rubyParts = (markup) =>
  [...String(markup ?? '').matchAll(/\{([^|{}]*)\|([^{}]*)\}|([^{}]+)/g)].map(([, base, reading, plain]) =>
    plain === undefined ? [base, reading] : [plain, null],
  );

export const rubyMarkup = (parts) => parts.map(([base, reading]) => (reading ? `{${base}|${reading}}` : base)).join('');

const audioUrl = (file) => `${LISTENING_AUDIO_PREFIX}${encodeURIComponent(file)}`;

/** Mỗi hoạt động có file nghe thành một bài nghe; mỗi file là một đoạn. */
export const unitsFrom = (data) => {
  const books = new Map((data.books ?? []).map((book) => [book.code, book]));
  return (data.lessons ?? []).flatMap((lesson) =>
    (lesson.activities ?? []).map((activity) => ({
      id: unitIdOf(lesson.book, lesson.lesson, activity.no),
      book: lesson.book,
      book_name_ja: books.get(lesson.book)?.name_ja ?? null,
      cefr: books.get(lesson.book)?.cefr ?? null,
      lesson: lesson.lesson,
      lesson_title_ja: lesson.title_ja,
      lesson_title_vi: lesson.title_vi,
      topic: lesson.topic,
      topic_ja: lesson.topic_ja,
      topic_vi: lesson.topic_vi,
      topic_mark: lesson.topic_mark,
      no: activity.no,
      title_ja: activity.title_ja,
      title_vi: activity.title_vi,
      clips: activity.tracks.map((track, index) => ({
        index,
        code: track.id,
        url: audioUrl(track.file),
        lines: track.lines.map((line, lineIndex) => ({
          index: lineIndex,
          speaker: line.speaker ?? null,
          text: line.text,
          ruby: line.ruby || line.text,
        })),
      })),
    })),
  );
};

/** Kho bài nghe, đọc file ở lần dùng đầu tiên. [load] để test truyền dữ liệu viết tay. */
export const createListeningContent = ({ load = () => JSON.parse(readFileSync(CONTENT_FILE, 'utf8')) } = {}) => {
  let cached = null;
  const all = () => (cached ??= unitsFrom(load()));
  return {
    units: () => all(),
    unit: (id) => all().find((unit) => unit.id === id) ?? null,
    /** Các bài cùng quyển: nguồn phương án sai khi sinh câu hỏi. */
    bookOf: (book) => all().filter((unit) => unit.book === book),
  };
};

export const listeningContent = createListeningContent();
