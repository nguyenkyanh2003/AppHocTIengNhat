import { loadVideoKeyPhrases } from './lesson-video-phrases.js';
import { SITUATIONAL_LESSONS } from './situational-lessons.js';

const CHOICES = 4;

/**
 * Đáp án đúng cộng ba đáp án nhiễu khác chữ, đáp án đúng xoay vòng vị trí theo
 * câu để người học không đoán được bằng vị trí. `confusable` loại đáp án nhiễu
 * tuy khác chữ nhưng cũng có thể coi là đúng.
 */
export const buildChoices = (pool, index, pick, confusable = () => false) => {
  const correct = pick(pool[index]);
  const distractors = [];
  for (let step = 1; step < pool.length && distractors.length < CHOICES - 1; step += 1) {
    const other = pool[(index + step) % pool.length];
    const candidate = pick(other);
    if (candidate === correct || distractors.includes(candidate) || confusable(pool[index], other)) continue;
    distractors.push(candidate);
  }
  if (distractors.length < CHOICES - 1) return null;

  const answers = distractors.map((content) => ({ content, is_correct: false }));
  answers.splice(index % CHOICES, 0, { content: correct, is_correct: true });
  return answers;
};

const meaningQuestions = (words) =>
  words
    .map((word, index) => {
      const answers = buildChoices(words, index, (w) => w.meaning);
      return (
        answers && {
          content: `「${word.word}」（${word.hiragana}）nghĩa là gì?`,
          answers,
          explanation: `${word.word}（${word.hiragana}）: ${word.meaning}`,
        }
      );
    })
    .filter(Boolean);

/** Từ viết toàn bằng kana thì "cách đọc" chính là mặt chữ — bỏ, không thành câu hỏi. */
const readingQuestions = (words) => {
  const withKanji = words.filter((word) => word.word !== word.hiragana);
  return withKanji
    .map((word, index) => {
      const answers = buildChoices(withKanji, index, (w) => w.hiragana);
      return (
        answers && {
          content: `Cách đọc của「${word.word}」là gì?`,
          answers,
          explanation: `${word.word} đọc là ${word.hiragana} — ${word.meaning}`,
        }
      );
    })
    .filter(Boolean);
};

/**
 * Mỗi câu thoại thành một câu hỏi; đáp án nhiễu là bản dịch của câu khác cùng
 * bài. Nhận cả lượt thoại soạn sẵn lẫn mẫu câu của video — cùng các trường
 * `speaker`, `text_ja`, `reading` (có thể thiếu), `text_vi`.
 */
const dialogueQuestions = (turns) =>
  turns
    .map((turn, index) => {
      const answers = buildChoices(turns, index, (t) => t.text_vi);
      const speaker = turn.speaker ? `${turn.speaker}:` : '';
      const reading = turn.reading ? `（${turn.reading}）` : '';
      return (
        answers && {
          content: `${speaker}「${turn.text_ja}」có nghĩa là gì?`,
          answers,
          explanation: `${turn.text_ja}${reading}— ${turn.text_vi}`,
        }
      );
    })
    .filter(Boolean);

/** "〜から (lý do)" → "〜から": chú thích tiếng Việt trong tên mẫu nói luôn đáp án. */
const patternName = (title) => title.replace(/\s*\([^()]*[A-Za-zÀ-ỹ][^()]*\)/g, '').trim();

/** Tên mẫu còn chữ tiếng Việt ("Thể bị động") thì nghĩa đã nằm trong tên, hỏi cũng bằng thừa. */
const namedInVietnamese = (name) => /[a-zà-ỹ]{2,}/i.test(name);

/** Các vế nghĩa của một mẫu: "Có lẽ..., không chừng..." → ["có lẽ", "không chừng"]. */
const meaningParts = (grammar) =>
  grammar.meaning
    .toLowerCase()
    .split(/[,;/()]|\.{3}/)
    .map((part) => part.trim())
    .filter(Boolean);

/**
 * Hai mẫu có vế nghĩa mở đầu giống nhau ("Có lẽ, chắc là..." và "Có lẽ...,
 * không chừng...") thì nghĩa của mẫu này cũng đúng cho mẫu kia, không làm đáp
 * án nhiễu cho nhau được.
 */
const similarMeaning = (a, b) =>
  meaningParts(a).some((x) =>
    meaningParts(b).some((y) => x === y || x.startsWith(`${y} `) || y.startsWith(`${x} `)),
  );

/** Nghĩa của mẫu, hỏi trong một câu cụ thể vì 〜から hay 〜そうです có nhiều nghĩa. */
const patternQuestions = (grammars) =>
  grammars
    .map((grammar, index) => {
      const name = patternName(grammar.title);
      const example = grammar.examples?.[0];
      if (!example || namedInVietnamese(name)) return null;
      const answers = buildChoices(grammars, index, (g) => g.meaning, similarMeaning);
      return (
        answers && {
          content: `Trong câu「${example.sentence}」, mẫu「${name}」diễn tả điều gì?`,
          answers,
          explanation: `${example.sentence} — ${example.meaning} Cấu trúc: ${grammar.structure}`,
        }
      );
    })
    .filter(Boolean);

/** Chọn câu tiếng Nhật đúng nghĩa; lấy câu ví dụ khác với câu đã hiện ở trên. */
const sentenceQuestions = (grammars) => {
  const pool = grammars
    .map((grammar) => ({ grammar, example: grammar.examples?.[1] ?? grammar.examples?.[0] }))
    .filter(({ example }) => example);
  return pool
    .map(({ grammar, example }, index) => {
      const answers = buildChoices(
        pool,
        index,
        (item) => item.example.sentence,
        (a, b) => a.example.meaning === b.example.meaning,
      );
      return (
        answers && {
          content: `Câu nào có nghĩa là “${example.meaning}”?`,
          answers,
          explanation: `${example.sentence} — mẫu ${grammar.title}: ${grammar.meaning}`,
        }
      );
    })
    .filter(Boolean);
};

const topicOf = (lesson) => lesson.title.replace(/^Tình huống:\s*/, '');

/**
 * Bài tập của một bài học, chưa có `lesson_id` — runner gắn sau khi tra bài
 * theo `title`. Bài không đủ từ để dựng câu 4 đáp án thì không sinh bài tập.
 *
 * `videoPhrases` là mẫu câu trong kịch bản video của bài; dùng khi bài không
 * có hội thoại soạn sẵn. Tiêu đề bài tập giữ nguyên dù đổi nguồn câu hỏi, để
 * bài tập đã có giữ `_id` và kết quả làm bài cũ vẫn trỏ đúng.
 */
export const exercisesForLesson = (lesson, videoPhrases = []) => {
  const fromVideo = !(lesson.dialogue?.length > 0);
  return [
    {
      title: `Nghĩa của từ — ${topicOf(lesson)}`,
      description: `Chọn nghĩa đúng của các từ trong bài "${topicOf(lesson)}".`,
      questions: meaningQuestions(lesson.vocabularies),
    },
    {
      title: `Cách đọc — ${topicOf(lesson)}`,
      type: 'Kanji',
      description: `Chọn cách đọc đúng của các từ có chữ Hán trong bài "${topicOf(lesson)}".`,
      questions: readingQuestions(lesson.vocabularies),
    },
    {
      title: `Hội thoại — ${topicOf(lesson)}`,
      type: 'Tổng hợp',
      description: fromVideo
        ? `Hiểu các mẫu câu trong video của bài "${topicOf(lesson)}".`
        : `Hiểu từng câu trong đoạn hội thoại của bài "${topicOf(lesson)}".`,
      questions: dialogueQuestions(fromVideo ? videoPhrases : lesson.dialogue),
    },
  ]
    .filter((exercise) => exercise.questions.length > 0)
    .map((exercise) => ({
      type: 'Từ vựng',
      ...exercise,
      level: lesson.level,
      time_limit: 0,
      pass_score: 60,
      is_active: true,
    }));
};

/**
 * Bài tập ngữ pháp của một bài, dựng từ các mẫu gắn với bài đó. Mẫu gắn với
 * bài chỉ có trong DB (`import-grammar-catalog.js` dò từ lời thoại video) nên
 * không nằm trong [SAMPLE_EXERCISES]; runner đọc ra rồi truyền vào. `null` khi
 * bài không đủ mẫu để dựng câu bốn đáp án.
 */
export const grammarExerciseForLesson = (lesson, grammars) => {
  const questions = [...patternQuestions(grammars), ...sentenceQuestions(grammars)];
  if (questions.length === 0) return null;
  return {
    title: `Ngữ pháp — ${topicOf(lesson)}`,
    type: 'Ngữ pháp',
    description: `Hiểu và nhận ra các mẫu ngữ pháp trong bài "${topicOf(lesson)}".`,
    questions,
    level: lesson.level,
    time_limit: 0,
    pass_score: 60,
    is_active: true,
  };
};

const VIDEO_PHRASES = loadVideoKeyPhrases();

/** Toàn bộ bài tập mẫu, kèm tiêu đề bài học để runner tra `lesson_id`. */
export const SAMPLE_EXERCISES = SITUATIONAL_LESSONS.flatMap((lesson) =>
  exercisesForLesson(lesson, VIDEO_PHRASES.get(lesson.title)).map((exercise) => ({
    lessonTitle: lesson.title,
    exercise,
  })),
);
