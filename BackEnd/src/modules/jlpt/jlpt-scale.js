/**
 * Quy điểm bài thi thử về thang 180 của kỳ thi JLPT thật, kèm điểm sàn từng
 * phần.
 *
 * Kỳ thi thật (jlpt.jp, "Scoring"):
 * - N1–N3 có ba phần, mỗi phần 0–60: Kiến thức ngôn ngữ (chữ, từ, ngữ pháp),
 *   Đọc hiểu, Nghe hiểu.
 * - N4–N5 gộp Kiến thức ngôn ngữ với Đọc hiểu thành một phần 0–120; Nghe hiểu 0–60.
 * - Đỗ khi tổng đạt điểm đỗ của cấp **và** không phần nào dưới điểm sàn
 *   (19 cho phần 60 điểm, 38 cho phần 120 điểm).
 *
 * Điểm thật là điểm quy chuẩn (equating) mà người ngoài không tính lại được;
 * ở đây quy tỉ lệ thuận từ điểm thô của từng phần, nên chỉ là **ước lượng**.
 *
 * Đề không có một phần nào đó (đề luyện tập soạn riêng chưa có phần Nghe) thì
 * không thể nói "đỗ JLPT": thang và điểm đỗ co lại theo đúng các phần đang có,
 * và kết quả ghi `complete: false` để app nói rõ.
 */

export const JLPT_SCORE_MAX = 180;

const PART_MIN = { 60: 19, 120: 38 };

const part = (key, label, sections, max) => ({ key, label, sections, max, min: PART_MIN[max] });

const THREE_PARTS = [
  part('language', 'Kiến thức ngôn ngữ', ['moji_goi', 'bunpou'], 60),
  part('reading', 'Đọc hiểu', ['dokkai'], 60),
  part('listening', 'Nghe hiểu', ['choukai'], 60),
];

const TWO_PARTS = [
  part('language_reading', 'Kiến thức ngôn ngữ · Đọc hiểu', ['moji_goi', 'bunpou', 'dokkai'], 120),
  part('listening', 'Nghe hiểu', ['choukai'], 60),
];

/** Điểm đỗ (trên 180) và cách chia phần của từng cấp. */
export const JLPT_LEVELS = {
  N1: { pass: 100, parts: THREE_PARTS },
  N2: { pass: 90, parts: THREE_PARTS },
  N3: { pass: 95, parts: THREE_PARTS },
  N4: { pass: 90, parts: TWO_PARTS },
  N5: { pass: 80, parts: TWO_PARTS },
};

const SECTIONS = ['moji_goi', 'bunpou', 'dokkai', 'choukai'];
const GROUPED = new Set(['dokkai', 'choukai']);

const questionScore = (question) => question?.score || 1;

/** Điểm thô tối đa của từng phần trong đề, cùng cách cộng điểm với lúc chấm. */
export const rawMaxBySection = (sections = {}) =>
  Object.fromEntries(
    SECTIONS.map((name) => {
      const items = sections[name] ?? [];
      const questions = GROUPED.has(name) ? items.flatMap((group) => group?.questions ?? []) : items;
      return [name, questions.reduce((sum, question) => sum + questionScore(question), 0)];
    }),
  );

const sum = (values) => values.reduce((total, value) => total + value, 0);

/**
 * Quy điểm thô [sectionScores] của đề cấp [level] (đề có [sections]) về thang 180.
 *
 * Trả `{ total, max, pass_mark, passed, complete, parts }`; mỗi phần có
 * `score`/`max`/`min` trên thang thật, `raw`/`raw_max` của đề, và
 * `available: false` khi đề không có câu nào cho phần đó.
 */
export const scaleJlptScore = ({ level, sections, sectionScores = {} }) => {
  const rule = JLPT_LEVELS[level] ?? JLPT_LEVELS.N3;
  const rawMax = rawMaxBySection(sections);

  const parts = rule.parts.map(({ key, label, sections: names, max, min }) => {
    const raw = sum(names.map((name) => Number(sectionScores[name]) || 0));
    const partRawMax = sum(names.map((name) => rawMax[name]));
    const available = partRawMax > 0;
    const score = available ? Math.round((Math.min(raw, partRawMax) / partRawMax) * max) : null;
    return { key, label, score, max, min, raw, raw_max: partRawMax, available, reached_min: available && score >= min };
  });

  const scored = parts.filter((entry) => entry.available);
  const max = sum(scored.map((entry) => entry.max));
  const complete = scored.length === parts.length;
  const passMark = complete ? rule.pass : Math.ceil((rule.pass * max) / JLPT_SCORE_MAX);
  const total = sum(scored.map((entry) => entry.score));

  return {
    total,
    max,
    pass_mark: passMark,
    passed: scored.length > 0 && total >= passMark && scored.every((entry) => entry.reached_min),
    complete,
    parts,
  };
};
