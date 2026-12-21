import { ApiError } from '../../shared/http/api-error.js';
import { buildQuiz, trapsUpTo } from './hanviet-quiz.js';
import { HANVIET_TRAPS } from './hanviet-traps.js';
import { hanvietRepository } from './hanviet.repository.js';

/** Số từ cùng gốc hiện trên trang một chữ Kanji. */
export const FAMILY_LIMIT = 12;

/** Lấy dư từ để còn đủ câu sau khi bỏ từ trùng bẫy và lấy nghĩa nhiễu. */
const POOL_EXTRA = 30;

/**
 * Từ đáng hiện trong họ từ: một từ ngắn viết bằng kana/kanji — không phải câu
 * mẫu (日本の生活に慣れましたか), không phải tên riêng (富士大学 "Tên trường…"),
 * và không chứa từ bẫy (勉強します đã có 勉強 ở khối bẫy).
 */
const FAMILY_WORD = /^[぀-ヿ一-鿿々]{1,6}$/;

const isFamilyWord = (word, trapWords) =>
  FAMILY_WORD.test(word.word) &&
  !/^tên\s/i.test(String(word.meaning ?? '').trim()) &&
  !trapWords.some((trap) => word.word.includes(trap));

const toWordDto = (word) => ({
  id: String(word._id),
  word: word.word,
  reading: word.hiragana ?? '',
  hanviet: word.hanviet,
  meaning: word.meaning,
  level: word.level ?? null,
});

const toTrapDto = ({ word, reading, hanviet, literal, meaning, level }) => ({
  word, reading, hanviet, literal, meaning, level,
});

/**
 * Đoán nghĩa qua Hán Việt: nối chữ Kanji với những từ người Việt đã biết qua âm Hán Việt,
 * và chỉ ra những chỗ âm Hán Việt dẫn đi sai nghĩa.
 */
export const createHanvietService = ({
  repository = hanvietRepository,
  traps = HANVIET_TRAPS,
  random = Math.random,
} = {}) => ({
  /** Họ từ của một chữ: từ cùng gốc (bỏ từ là bẫy) và các bẫy chứa chữ đó. */
  async family(kanjiId) {
    const kanji = await repository.findKanji(kanjiId);
    if (!kanji) throw ApiError.notFound('Không tìm thấy chữ Kanji.');

    const own = traps.filter((trap) => trap.word.includes(kanji.character));
    const trapWords = own.map((trap) => trap.word);
    // Lấy dư gấp ba vì câu mẫu và tên riêng bị lọc ở đây, không lọc được ở DB.
    const words = await repository.wordsContaining({ character: kanji.character, limit: FAMILY_LIMIT * 3 });

    return {
      kanji: {
        id: String(kanji._id),
        character: kanji.character,
        hanviet: kanji.hanviet ?? '',
        meaning: kanji.meaning ?? '',
      },
      words: words.filter((word) => isFamilyWord(word, trapWords)).slice(0, FAMILY_LIMIT).map(toWordDto),
      traps: own.map(toTrapDto),
    };
  },

  /** Một lượt luyện [count] câu cho người học cấp [level]. */
  async quiz({ level, count }) {
    const sample = await repository.sampleWords({ level, size: count + POOL_EXTRA });
    return buildQuiz({
      words: sample.slice(0, count),
      traps: trapsUpTo(traps, level),
      pool: sample.map((word) => word.meaning),
      count,
      random,
    });
  },
});

export const hanvietService = createHanvietService();

export default hanvietService;
