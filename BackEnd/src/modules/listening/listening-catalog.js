/**
 * Luyện nghe — phần thuần: sinh câu hỏi cho một bài nghe いろどり và chấm.
 * Không đụng DB hay file, nên test chạy trên dữ liệu viết tay.
 *
 * Một **bài nghe** là một hoạt động 聞きましょう của giáo trình: vài đoạn
 * ngắn (mỗi đoạn một file âm thanh) cùng một tình huống. Câu hỏi sinh từ lời
 * thoại thật nên đáp án luôn khớp với đoạn nghe; phương án sai lấy từ đoạn
 * khác cùng bài trước, rồi mới tới bài khác cùng quyển.
 *
 * Câu hỏi "co giãn" theo từng đoạn: đoạn có con số thì hỏi con số (giá tiền,
 * giờ, sân ga…), đoạn có tên người thì hỏi ai nói, hội thoại nhiều lượt thì
 * hỏi câu mở đầu và câu đáp, thông báo thì hỏi nội dung thông báo. Mỗi lượt
 * xoay vòng các dạng để không lặp một kiểu, và mỗi lượt (hạt giống khác) là
 * một bộ câu khác.
 */

import { rubyMarkup, rubyParts } from './listening-content.js';

export const QUESTION_TYPES = Object.freeze([
  'gist',
  'hear_sentence',
  'fill_blank',
  'number',
  'response',
  'speaker',
  'opening',
]);

/** Tối đa ngần này câu một lượt, kể cả câu ý chính. */
export const MAX_QUESTIONS = 10;

/** Đạt khi đúng từ ngần này phần trăm. */
export const PASS_SCORE = 60;

const BLANK = '＿＿＿';

/** Câu làm phương án: đủ dài để không đoán bừa, đủ ngắn để đọc nhanh trên điện thoại. */
const MIN_CHOICE = 4;
const MAX_CHOICE = 40;

/** Câu đáp quá ngắn ("はい。") thì hợp với gần như mọi câu hỏi. */
const MIN_RESPONSE = 5;

const KANJI = /^[㐀-鿿々]+$/;
const HIRAGANA = /[ぁ-ゟ]/;
const PARTICLES = new Set([...'がをはのにもとでへやか、。？！']);
const KATAKANA_WORD = /[ァ-ヺー]{3,}/g;
const NUMBER = /(\d{1,3}(?:,\d{3})+|\d+)(番線|時間|週間|か月|ヶ月|メートル|グラム|ページ|キロ|ドル|円|時|分|階|歳|人|個|つ|号|番|日|月|年|回|枚|本|杯|km|g|m|%|度|台|冊|泊|名|秒|点)/g;

/** Vai thì đổi sang tiếng Việt; tên riêng giữ nguyên. */
const ROLES = Object.freeze({
  客: 'Khách',
  店員: 'Nhân viên cửa hàng',
  上司: 'Cấp trên',
  駅員: 'Nhân viên nhà ga',
  銀行員: 'Nhân viên ngân hàng',
  乗客: 'Hành khách',
  会社の人: 'Người trong công ty',
  管理人: 'Người quản lý toà nhà',
  消防署の人: 'Người của sở cứu hoả',
});

/** Người nói đặt tên được: bỏ A/B, nhóm nhiều người và loa thông báo. */
const namedSpeaker = (speaker) =>
  Boolean(speaker) && !/^[A-DＡ-Ｄ]$/.test(speaker) && !/[・＋]|全員|アナウンス|参加者/.test(speaker);

export const speakerLabel = (speaker) => ROLES[speaker] ?? speaker;

/** Đoạn là hội thoại, lời một người, hay thông báo (không có người nói). */
export const clipKind = (clip) => {
  const speakers = new Set(clip.lines.map((line) => line.speaker).filter(Boolean));
  if (speakers.size === 0 || [...speakers].every((speaker) => /アナウンス/.test(speaker))) return 'announcement';
  return speakers.size === 1 ? 'monologue' : 'dialogue';
};

const PROMPTS = Object.freeze({
  gist: {
    dialogue: 'Nghe đoạn hội thoại. Hai người đang nói chuyện gì?',
    monologue: 'Nghe đoạn nói. Người nói đang nói về chuyện gì?',
    announcement: 'Nghe thông báo. Thông báo nói về chuyện gì?',
  },
  hear_sentence: {
    dialogue: 'Câu nào có trong đoạn hội thoại bạn vừa nghe?',
    monologue: 'Câu nào có trong đoạn bạn vừa nghe?',
    announcement: 'Câu nào có trong thông báo bạn vừa nghe?',
  },
  fill_blank: 'Nghe và chọn từ còn thiếu trong câu.',
  number: 'Nghe kỹ con số. Chỗ trống là bao nhiêu?',
  response: 'Trong đoạn vừa nghe, người kia đáp lại câu này thế nào?',
  speaker: 'Trong đoạn vừa nghe, ai nói câu này?',
  opening: 'Nghe đoạn hội thoại. Câu nào được nói đầu tiên?',
});

const promptOf = (type, clip) => {
  const prompt = PROMPTS[type];
  return typeof prompt === 'string' ? prompt : prompt[clip ? clipKind(clip) : 'dialogue'];
};

/** Bộ sinh số giả ngẫu nhiên có hạt giống: cùng hạt giống thì cùng bộ câu hỏi. */
export const randomFrom = (seed) => {
  let state = (Number(seed) >>> 0) || 1;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
};

const shuffle = (items, random) => {
  const result = [...items];
  for (let i = result.length - 1; i > 0; i -= 1) {
    const j = Math.floor(random() * (i + 1));
    [result[i], result[j]] = [result[j], result[i]];
  }
  return result;
};

const isFragment = (text) => /…|\.\.\./.test(text);
const fitsChoice = (text, min = MIN_CHOICE) =>
  text.length >= min && text.length <= MAX_CHOICE && !isFragment(text);

/** Chỉ xếp theo độ dài trên một mẫu ngẫu nhiên cỡ này: kho cả quyển có vài nghìn câu. */
const SAMPLE = 40;

/**
 * Ba phương án sai: khác đáp án, khác nhau, độ dài gần đáp án để không đoán
 * được bằng mắt; lấy từ [near] trước rồi mới tới [far].
 */
const distractorsFor = (answer, near, far, random, { count = 3, reject = () => false } = {}) => {
  const picked = [];
  const seen = new Set([answer]);
  for (const group of [near, far]) {
    const sample = [];
    for (const text of shuffle(group, random)) {
      if (sample.length === SAMPLE) break;
      if (text && !seen.has(text) && !sample.includes(text) && !reject(text)) sample.push(text);
    }
    sample.sort((a, b) => Math.abs(a.length - answer.length) - Math.abs(b.length - answer.length));
    for (const text of sample) {
      if (picked.length === count) break;
      picked.push(text);
      seen.add(text);
    }
  }
  return picked.length === count ? picked : null;
};

const makeQuestion = (type, { clip, line = null, text = null, answer, distractors, random }) => {
  const choices = shuffle([answer, ...distractors], random);
  return {
    type,
    prompt: promptOf(type, clip),
    clip: clip.index,
    text,
    choices,
    answer: choices.indexOf(answer),
    line: line && { clip: clip.index, index: line.index },
  };
};

/** Kết quả tính theo từng bài, nhớ lại giữa các câu hỏi và các lượt. */
const memo = (compute) => {
  const cache = new WeakMap();
  return (unit) => {
    if (!cache.has(unit)) cache.set(unit, compute(unit));
    return cache.get(unit);
  };
};

const unitLines = memo((unit) => unit.clips.flatMap((clip) => clip.lines.map((line) => line.text)));
const linesOf = (units) => units.flatMap(unitLines);

/** Câu đáp: câu nối tiếp lời của người khác — phương án sai của dạng đáp lời cũng phải là câu đáp. */
const repliesOfClip = (clip) =>
  clip.lines.filter((line, index) => index > 0 && line.speaker && line.speaker !== clip.lines[index - 1].speaker).map((line) => line.text);
const unitReplies = memo((unit) => unit.clips.flatMap(repliesOfClip));
const repliesOf = (units) => units.flatMap(unitReplies);

/** Từ đục lỗ được trong một câu: chữ Hán có furigana (danh từ) và từ katakana. */
export const blankableWords = (line) => {
  const parts = rubyParts(line.ruby);
  const words = [];
  parts.forEach(([base, reading], index) => {
    if (!reading || !KANJI.test(base) || [...reading].length < 2) return;
    // Chữ Hán đứng trước đuôi động từ/tính từ (好|す き) không tách ra được;
    // đơn vị sau con số (300円) đã có dạng câu con số lo.
    const next = parts[index + 1]?.[0]?.[0];
    if (next && HIRAGANA.test(next) && !PARTICLES.has(next)) return;
    if (/\d$/.test(parts[index - 1]?.[0] ?? '')) return;
    words.push({ kind: 'kanji', part: index, answer: reading });
  });
  parts.forEach(([base, reading], index) => {
    if (reading) return;
    for (const match of base.matchAll(KATAKANA_WORD)) {
      // Tên người (ルイスさん) nghe thì dễ, nhưng đoán được bằng mắt từ đề.
      if (/^ー+$/.test(match[0]) || /^(さん|くん|ちゃん|様)/.test(base.slice(match.index + match[0].length))) continue;
      words.push({ kind: 'katakana', part: index, at: match.index, answer: match[0] });
    }
  });
  return words;
};

const blankOut = (line, word) => {
  const parts = rubyParts(line.ruby).map((part) => [...part]);
  if (word.kind === 'kanji') {
    parts[word.part] = [BLANK, null];
  } else {
    const [base] = parts[word.part];
    parts[word.part] = [base.slice(0, word.at) + BLANK + base.slice(word.at + word.answer.length), null];
  }
  return rubyMarkup(parts);
};

const unitWords = memo((unit) =>
  unit.clips.flatMap((clip) => clip.lines.flatMap((line) => blankableWords(line))),
);
const wordsOf = (units, kind) =>
  units.flatMap((unit) => unitWords(unit).filter((word) => word.kind === kind).map((word) => word.answer));

/** Con số trong câu: `300円`, `1,980円`, `7時`, `2番線`… */
export const numbersIn = (text) =>
  [...String(text).matchAll(NUMBER)].map((match) => ({
    at: match.index,
    raw: match[0],
    value: Number(match[1].replace(/,/g, '')),
    digits: match[1],
    counter: match[2],
  }));

/** Chữ số dễ nghe nhầm với nhau: よん/なな/しち/いち, ご/きゅう… */
const CONFUSABLE = Object.freeze({
  0: [], 1: [7], 2: [5], 3: [8], 4: [7, 8], 5: [9, 2], 6: [9], 7: [1, 4], 8: [3, 4], 9: [5, 6],
});

const LIMITS = Object.freeze({ つ: 9, 時: 24, 分: 59, 月: 12, 日: 31, 歳: 120, 階: 99, 番線: 40, 秒: 59 });

const formatNumber = (value, { digits, counter }) => {
  const text = digits.includes(',') || value >= 10000 ? value.toLocaleString('en-US') : String(value);
  return `${text}${counter}`;
};

/** Phương án sai cho một con số: đổi chữ số dễ nghe nhầm, đảo chữ số, gấp/chia mười. */
export const numberVariants = (number) => {
  const { value, counter } = number;
  const digits = String(value);
  const variants = [];
  [...digits].forEach((digit, index) => {
    for (const swap of CONFUSABLE[digit]) {
      if (index === 0 && swap === 0) continue;
      variants.push(Number(digits.slice(0, index) + swap + digits.slice(index + 1)));
    }
  });
  if (digits.length >= 2) variants.push(Number(digits[1] + digits[0] + digits.slice(2)));
  variants.push(value * 10, value + 1, value - 1);
  if (value % 10 === 0) variants.push(value / 10);
  const limit = LIMITS[counter] ?? Infinity;
  return [...new Set(variants)]
    .filter((candidate) => Number.isInteger(candidate) && candidate > 0 && candidate !== value && candidate <= limit)
    .map((candidate) => formatNumber(candidate, number));
};

/** Mỗi dạng câu hỏi dựng từ một câu thoại của một đoạn; không dựng được thì `null`. */
const builders = {
  hear_sentence: ({ clip, line, unit, pool, random }) => {
    if (!fitsChoice(line.text)) return null;
    const inClip = new Set(clip.lines.map((other) => other.text));
    const distractors = distractorsFor(
      line.text,
      unit.clips.filter((other) => other !== clip).flatMap((other) => other.lines.map((l) => l.text)),
      linesOf(pool),
      random,
      { reject: (text) => inClip.has(text) || !fitsChoice(text) },
    );
    return distractors && makeQuestion('hear_sentence', { clip, line, answer: line.text, distractors, random });
  },

  fill_blank: ({ clip, line, unit, pool, random }) => {
    // Câu chỉ còn mỗi chỗ trống ("＿＿＿です。") thì không còn gì để nghe theo.
    const words = blankableWords(line).filter((word) => line.text.length - word.answer.length >= 4);
    if (words.length === 0) return null;
    const word = words[Math.floor(random() * words.length)];
    const inLine = new Set(blankableWords(line).map((other) => other.answer));
    const distractors = distractorsFor(word.answer, wordsOf([unit], word.kind), wordsOf(pool, word.kind), random, {
      // Từ đã có trong câu thì điền vào cũng "đúng" — không làm phương án sai.
      reject: (text) => line.text.includes(text) || inLine.has(text),
    });
    return distractors && makeQuestion('fill_blank', { clip, line, text: blankOut(line, word), answer: word.answer, distractors, random });
  },

  number: ({ clip, line, random }) => {
    const numbers = numbersIn(line.text);
    if (numbers.length === 0) return null;
    const number = numbers[Math.floor(random() * numbers.length)];
    const variants = numberVariants(number).filter((text) => !line.text.includes(text));
    if (variants.length < 3) return null;
    // Biến thể dễ nghe nhầm đứng đầu danh sách: ưu tiên chúng.
    const distractors = [...variants.slice(0, 2), ...shuffle(variants.slice(2), random)].slice(0, 3);
    const text = line.text.slice(0, number.at) + BLANK + line.text.slice(number.at + number.raw.length);
    return makeQuestion('number', { clip, line, text, answer: number.raw, distractors, random });
  },

  response: ({ clip, line, unit, pool, random }) => {
    const reply = clip.lines[line.index + 1];
    if (!reply || !line.speaker || !reply.speaker || reply.speaker === line.speaker) return null;
    if (!fitsChoice(reply.text, MIN_RESPONSE)) return null;
    const inClip = new Set(clip.lines.map((other) => other.text));
    const distractors = distractorsFor(
      reply.text,
      unit.clips.filter((other) => other !== clip).flatMap(repliesOfClip),
      repliesOf(pool),
      random,
      { reject: (text) => inClip.has(text) || !fitsChoice(text, MIN_RESPONSE) },
    );
    return distractors && makeQuestion('response', { clip, line, text: line.ruby, answer: reply.text, distractors, random });
  },

  speaker: ({ clip, line, unit, random }) => {
    if (!namedSpeaker(line.speaker)) return null;
    const own = [...new Set(clip.lines.map((other) => other.speaker).filter(namedSpeaker))];
    if (own.length < 2) return null;
    const lesson = unit.clips.flatMap((other) => other.lines.map((l) => l.speaker)).filter(namedSpeaker);
    const answer = speakerLabel(line.speaker);
    const others = [...new Set([...shuffle(own, random), ...shuffle(lesson, random)].map(speakerLabel))]
      .filter((name) => name !== answer)
      .slice(0, 3);
    if (others.length < 2) return null;
    return makeQuestion('speaker', { clip, line, text: line.ruby, answer, distractors: others, random });
  },

  opening: ({ clip, line, unit, random }) => {
    if (line.index !== 0 || clip.lines.length < 3 || !fitsChoice(line.text, 3)) return null;
    const distractors = distractorsFor(
      line.text,
      clip.lines.slice(1).map((other) => other.text),
      unit.clips.filter((other) => other !== clip).flatMap((other) => other.lines.map((l) => l.text)),
      random,
      { reject: (text) => !fitsChoice(text, 3) },
    );
    return distractors && makeQuestion('opening', { clip, line, answer: line.text, distractors, random });
  },
};

const LINE_TYPES = Object.keys(builders);

/**
 * Dạng nên hỏi trước cho một đoạn — "nét riêng" của đoạn đó: con số, tên
 * người, lượt thoại; còn lại xếp ngẫu nhiên.
 */
const preferredTypes = (clip, random) => {
  const first = [];
  if (clip.lines.some((line) => numbersIn(line.text).length > 0)) first.push('number');
  if (new Set(clip.lines.map((line) => line.speaker).filter(namedSpeaker)).size >= 2) first.push('speaker');
  if (clipKind(clip) === 'dialogue' && clip.lines.length >= 3) first.push(random() < 0.5 ? 'opening' : 'response');
  return [...first, ...shuffle(LINE_TYPES.filter((type) => !first.includes(type)), random)];
};

/** Số câu một lượt: hai câu mỗi đoạn cộng câu ý chính, ít nhất 6, nhiều nhất 10. */
export const targetCount = (unit) => Math.min(MAX_QUESTIONS, 1 + Math.max(5, unit.clips.length * 2));

/**
 * Bộ câu hỏi của một lượt. [pool] là các bài khác cùng quyển, làm nguồn
 * phương án sai. Cùng [seed] thì cùng bộ câu hỏi — server chấm lại bằng
 * chính hạt giống client gửi lên, không cần lưu đề.
 */
export const buildSession = ({ unit, pool, seed }) => {
  const random = randomFrom(seed);
  const others = pool.filter((other) => other.id !== unit.id);
  const target = targetCount(unit);
  const questions = [];

  // Ý chính: nghe một đoạn, chọn tình huống đúng. Phương án sai lấy ở chủ đề
  // khác: hai tình huống cùng chủ đề (mua đồ, hỏi giá) dễ cùng khớp một đoạn.
  const gistClip = unit.clips[Math.floor(random() * unit.clips.length)];
  const gistDistractors = distractorsFor(
    unit.title_vi,
    [],
    others.filter((other) => other.topic !== unit.topic).map((other) => other.title_vi),
    random,
  );
  if (gistClip && gistDistractors) {
    questions.push(makeQuestion('gist', { clip: gistClip, answer: unit.title_vi, distractors: gistDistractors, random }));
  }

  // Xoay vòng các đoạn; mỗi lượt qua một đoạn lấy dạng ít dùng nhất trong
  // các dạng hợp với đoạn đó, để một lượt có đủ kiểu thay vì mười câu giống nhau.
  const order = shuffle(unit.clips, random);
  const plans = new Map(order.map((clip) => [clip, preferredTypes(clip, random)]));
  const usedOnClip = new Map(order.map((clip) => [clip, new Set()]));
  const usedLines = new Set();
  const typeCount = Object.fromEntries(LINE_TYPES.map((type) => [type, 0]));

  let added = true;
  while (questions.length < target && added) {
    added = false;
    for (const clip of order) {
      if (questions.length >= target) break;
      const candidates = plans
        .get(clip)
        .filter((type) => !usedOnClip.get(clip).has(type))
        .map((type, rank) => ({ type, rank }))
        .sort((a, b) => typeCount[a.type] - typeCount[b.type] || a.rank - b.rank);
      for (const { type } of candidates) {
        usedOnClip.get(clip).add(type);
        const lines = shuffle(clip.lines, random).filter((line) => !usedLines.has(`${type}:${clip.index}:${line.index}`));
        const built = lines.reduce(
          (found, line) => found ?? builders[type]({ clip, line, unit, pool: others, random }),
          null,
        );
        if (!built) continue;
        usedLines.add(`${type}:${clip.index}:${built.line.index}`);
        typeCount[type] += 1;
        questions.push(built);
        added = true;
        break;
      }
    }
  }

  return questions.map((item, index) => ({ id: `q${index + 1}`, ...item }));
};

/** Câu hỏi gửi cho client: không kèm đáp án. */
export const publicQuestion = ({ answer: _answer, ...item }) => item;

/** Bài nghe khi trả ra danh sách: bỏ lời thoại. */
export const summaryOf = ({ clips, ...unit }) => ({ ...unit, clip_count: clips.length });

/** Từ cần chú ý trước khi nghe: chữ Hán có furigana xuất hiện nhiều nhất trong bài. */
export const keywordsOf = (unit, limit = 10) => {
  const counts = new Map();
  for (const clip of unit.clips) {
    for (const line of clip.lines) {
      for (const [base, reading] of rubyParts(line.ruby)) {
        if (!reading || !KANJI.test(base)) continue;
        const key = `${base}|${reading}`;
        counts.set(key, (counts.get(key) ?? 0) + 1);
      }
    }
  }
  return [...counts.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, limit)
    .map(([key]) => {
      const [word, reading] = key.split('|');
      return { word, reading };
    });
};

/**
 * Chấm một lượt. Câu bỏ trống tính là sai; câu trả lời cho id lạ bị bỏ qua.
 * @returns `{ score, correctCount, passed, review }`.
 */
export const scoreSession = ({ questions, answers }) => {
  const chosen = new Map(answers.map((item) => [item.question_id, item.choice]));
  const review = questions.map((item) => {
    const choice = chosen.has(item.id) ? chosen.get(item.id) : null;
    return {
      question_id: item.id,
      type: item.type,
      answer: item.answer,
      choice,
      correct: choice === item.answer,
      clip: item.clip,
      line: item.line,
    };
  });
  const correctCount = review.filter((item) => item.correct).length;
  const score = questions.length === 0 ? 0 : Math.round((correctCount * 100) / questions.length);
  return { score, correctCount, passed: score >= PASS_SCORE, review };
};
