/**
 * Đề luyện tập JLPT soạn riêng cho app — phần thuần của `import-jlpt-mock.js`.
 *
 * Mỗi cấp một tệp `data/content/jlpt-mock-n{5..1}.json` theo đúng khuôn model
 * `JLPT`, chỉ thiếu điểm: câu đơn (Từ vựng, Ngữ pháp) 1 điểm, câu trong nhóm
 * (Đọc hiểu, Nghe) 2 điểm — như cách chấm của đề N3 7/2024. Tổng điểm tính từ
 * câu hỏi, điểm đỗ là 60% tổng.
 *
 * Năm đề soạn riêng chưa có phần Nghe: app chưa có file âm thanh soạn riêng, và
 * câu nghe không có âm thanh thì không làm được. Đề có file nghe (N5 7/2024) đi
 * qua cùng hàm kiểm và tính điểm này.
 */

export const PASS_RATIO = 0.6;
const SINGLE = ['moji_goi', 'bunpou'];
const GROUPED = ['dokkai', 'choukai'];

const scored = (question, score) => ({ ...question, score });

/** Đề đầy đủ để ghi vào DB: thêm điểm, tổng điểm, điểm đỗ, trạng thái xuất bản. */
export const buildMockExam = (raw) => {
  const sections = {
    ...Object.fromEntries(SINGLE.map((name) => [name, (raw.sections?.[name] ?? []).map((q) => scored(q, 1))])),
    ...Object.fromEntries(
      GROUPED.map((name) => [
        name,
        (raw.sections?.[name] ?? []).map((group) => ({
          ...group,
          questions: (group.questions ?? []).map((q) => scored({ ...q, mondai: group.mondai }, 2)),
        })),
      ]),
    ),
  };
  const total =
    SINGLE.reduce((sum, name) => sum + sections[name].length, 0) +
    GROUPED.reduce((sum, name) => sum + sections[name].reduce((n, group) => n + group.questions.length * 2, 0), 0);
  return {
    title: raw.title,
    description: raw.description,
    level: raw.level,
    ...(raw.year && { year: raw.year, month: raw.month }),
    time_limit: raw.time_limit,
    total_score: total,
    pass_score: Math.ceil(total * PASS_RATIO),
    is_published: true,
    is_active: true,
    sections,
  };
};

const questionProblems = (question, where, { minChoices = 4 } = {}) => {
  const problems = [];
  if (typeof question.question_text !== 'string' || !question.question_text.trim()) problems.push(`${where}: thiếu đề`);
  const choices = question.choices ?? [];
  if (choices.length < minChoices || choices.length > 4) {
    problems.push(`${where}: cần ${minChoices === 4 ? 'đúng 4' : `${minChoices}–4`} lựa chọn`);
  }
  if (new Set(choices.map((c) => String(c).trim())).size !== choices.length) problems.push(`${where}: lựa chọn trùng nhau`);
  if (!Number.isInteger(question.correct_answer) || question.correct_answer < 0 || question.correct_answer >= Math.min(choices.length, 4)) {
    problems.push(`${where}: đáp án phải trỏ vào một lựa chọn`);
  }
  if (typeof question.explanation !== 'string' || !question.explanation.trim()) problems.push(`${where}: thiếu giải thích`);
  return problems;
};

/** Danh sách lỗi của một đề thô (rỗng nghĩa là hợp lệ). */
export const validateMockExam = (raw) => {
  const problems = [];
  if (!/^N[1-5]$/.test(raw.level ?? '')) problems.push('cấp không hợp lệ');
  if (!raw.title?.includes(raw.level)) problems.push('tiêu đề phải ghi cấp');
  for (const name of SINGLE) {
    (raw.sections?.[name] ?? []).forEach((q, i) => {
      if (!Number.isInteger(q.mondai)) problems.push(`${name}[${i}]: thiếu mondai`);
      problems.push(...questionProblems(q, `${name}[${i}]`));
    });
  }
  for (const name of GROUPED) {
    // Câu nghe 問題3–4 chỉ đọc ba phương án như đề thật.
    const rule = { minChoices: name === 'choukai' ? 3 : 4 };
    (raw.sections?.[name] ?? []).forEach((group, g) => {
      if (!Number.isInteger(group.mondai)) problems.push(`${name}[${g}]: thiếu mondai`);
      if (!(group.questions ?? []).length) problems.push(`${name}[${g}]: nhóm không có câu hỏi`);
      (group.questions ?? []).forEach((q, i) => problems.push(...questionProblems(q, `${name}[${g}][${i}]`, rule)));
    });
  }
  return problems;
};
