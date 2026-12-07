import { JLPT_LEVELS } from '../../shared/http/schemas.js';

/**
 * Trò "đoán nghĩa qua Hán Việt", viết dưới dạng hàm thuần: nhận từ đã lấy
 * sẵn và một hàm ngẫu nhiên, trả câu hỏi. Test truyền `random` cố định.
 */

/** Số lựa chọn mỗi câu. */
export const CHOICES = 4;

/** Nghĩa ngắn để làm lựa chọn: vế đầu trước dấu chấm phẩy. */
export const shortMeaning = (meaning) => String(meaning ?? '').split(/[;；]/)[0].trim();

/**
 * Lựa chọn viết hoa chữ đầu cho đồng đều: nghĩa trong kho từ vựng viết hoa,
 * nghĩa trong danh sách bẫy viết thường, đặt cạnh nhau sẽ lộ đáp án.
 */
export const choiceText = (meaning) => {
  const text = shortMeaning(meaning);
  return text.charAt(0).toLocaleUpperCase('vi') + text.slice(1);
};

const sameMeaning = (a, b) => shortMeaning(a).toLocaleLowerCase('vi') === shortMeaning(b).toLocaleLowerCase('vi');

/** Fisher–Yates với nguồn ngẫu nhiên truyền vào. */
export const shuffle = (items, random) => {
  const result = [...items];
  for (let index = result.length - 1; index > 0; index -= 1) {
    const pick = Math.floor(random() * (index + 1));
    [result[index], result[pick]] = [result[pick], result[index]];
  }
  return result;
};

/**
 * Bẫy hợp với người học [level]: cùng cấp và các cấp dễ hơn — người học N3
 * vẫn nên gặp lại 勉強, người học N5 chưa cần 検討.
 */
export const trapsUpTo = (traps, level) => {
  const reach = JLPT_LEVELS.indexOf(level);
  return traps.filter((trap) => JLPT_LEVELS.indexOf(trap.level) <= reach);
};

/** Lấy [count] nghĩa nhiễu khác nghĩa đúng và khác nhau đôi một. */
const distractorsFor = (correct, pool, count, random) => {
  const picked = [];
  for (const meaning of shuffle(pool, random)) {
    if (picked.length === count) break;
    if (sameMeaning(meaning, correct) || picked.some((other) => sameMeaning(other, meaning))) continue;
    picked.push(choiceText(meaning));
  }
  return picked;
};

const withChoices = (base, correct, wrong, random) => {
  const choices = shuffle([choiceText(correct), ...wrong], random);
  return { ...base, choices, answer: choices.indexOf(choiceText(correct)) };
};

/** Câu hỏi từ một từ vựng: nhìn chữ + âm Hán Việt, chọn nghĩa. */
export const wordQuestion = (word, pool, random) =>
  withChoices(
    {
      id: String(word._id),
      word: word.word,
      reading: word.hiragana ?? '',
      hanviet: word.hanviet,
      trap: false,
      explanation: `${word.hanviet} → ${word.meaning}`,
    },
    word.meaning,
    distractorsFor(word.meaning, pool, CHOICES - 1, random),
    random,
  );

/**
 * Câu hỏi bẫy: nghĩa đoán theo âm Hán Việt luôn nằm trong các lựa chọn —
 * đó chính là chỗ người học cần tập không mắc.
 */
export const trapQuestion = (trap, pool, random) =>
  withChoices(
    {
      id: `trap:${trap.word}`,
      word: trap.word,
      reading: trap.reading,
      hanviet: trap.hanviet,
      trap: true,
      explanation: `Bẫy Hán Việt: ${trap.word} (${trap.hanviet}) không phải “${shortMeaning(trap.literal)}” mà là “${trap.meaning}”.`,
    },
    trap.meaning,
    [choiceText(trap.literal), ...distractorsFor(trap.meaning, [...pool].filter((m) => !sameMeaning(m, trap.literal)), CHOICES - 2, random)],
    random,
  );

/**
 * Một lượt luyện: khoảng một phần tư là câu bẫy, còn lại là từ thường của
 * cấp đó, xáo lẫn vào nhau. Câu nào không đủ lựa chọn (cấp quá ít từ) thì bỏ
 * chứ không ra câu chỉ có hai đáp án.
 */
export const buildQuiz = ({ words, traps, pool, count, random }) => {
  const trapCount = Math.min(traps.length, Math.max(1, Math.round(count / 4)));
  const chosenTraps = shuffle(traps, random).slice(0, trapCount);
  const trapWords = new Set(chosenTraps.map((trap) => trap.word));
  const plain = words.filter((word) => !trapWords.has(word.word)).slice(0, count - chosenTraps.length);

  const questions = [
    ...chosenTraps.map((trap) => trapQuestion(trap, pool, random)),
    ...plain.map((word) => wordQuestion(word, pool, random)),
  ].filter((question) => question.choices.length === CHOICES);

  return shuffle(questions, random);
};
