import { database } from '../../shared/db/database.js';
import { jlptQuestionGroups, jlptQuestions } from '../../shared/db/tables.js';

export const JLPT_SECTIONS = Object.freeze(['moji_goi', 'bunpou', 'dokkai', 'choukai']);
const GROUP_SECTIONS = new Set(['dokkai', 'choukai']);

/** Vị trí trong đề chỉ dùng để dựng lại đề, không trả ra ngoài. */
const readQuestion = ({ exam, group, section, position, ...question }) => question;
const readGroup = ({ _id, exam, section, position, ...group }) => group;

/**
 * Dựng bốn phần thi của mỗi đề từ hai bảng: `moji_goi`, `bunpou` là danh sách câu; `dokkai`,
 * `choukai` là danh sách nhóm, mỗi nhóm một đoạn đọc hoặc đoạn nghe kèm các câu của nó.
 */
export const createJlptSectionRepository = ({ db = database } = {}) => {
  const read = async (table, examIds, sections, session) =>
    (await db.on(session)(table.name).where(table.matching({ exam: examIds, section: sections })).orderBy('position')).map(table.fromRow);

  return {
    /** `Map(examId → { moji_goi, bunpou, dokkai, choukai })`, chỉ gồm các phần trong [sections]. */
    async findByExams(examIds, { sections = JLPT_SECTIONS, session } = {}) {
      const [questions, groups] = [
        await read(jlptQuestions, examIds, sections, session),
        await read(jlptQuestionGroups, examIds, sections.filter((section) => GROUP_SECTIONS.has(section)), session),
      ];
      const questionsOfGroup = Map.groupBy(questions, (question) => question.group);
      const inSection = (docs, exam, section) => docs.filter((doc) => doc.exam === exam && doc.section === section);

      return new Map(examIds.map((exam) => [exam, Object.fromEntries(sections.map((section) => [
        section,
        GROUP_SECTIONS.has(section)
          ? inSection(groups, exam, section).map((group) => ({
            ...readGroup(group),
            questions: (questionsOfGroup.get(group._id) ?? []).map(readQuestion),
          }))
          : inSection(questions, exam, section).map(readQuestion),
      ]))]));
    },
  };
};

export const jlptSectionRepository = createJlptSectionRepository();
