import { database } from '../../shared/db/database.js';
import { jlptExams, jlptResults } from '../../shared/db/tables.js';
import { jlptSectionRepository } from './jlpt-section.repository.js';

/**
 * Truy vấn MySQL của việc nộp đề JLPT.
 *
 * `jlpt_results` giữ **một** dòng cho mỗi cặp (người học, đề), nên nó là "kết quả gần nhất"
 * chứ không phải nhật ký từng lượt thi. Điểm của từng lượt nằm trong receipt của
 * `activity_events`; ở đây chỉ cập nhật dòng gần nhất.
 */
export const createJlptSubmissionRepository = ({ db = database, sections = jlptSectionRepository } = {}) => ({
  async findExam(id, { session } = {}) {
    const exam = jlptExams.fromRow(await db.on(session)(jlptExams.name).where({ id }).first());
    return exam && { ...exam, sections: (await sections.findByExams([id], { session })).get(id) };
  },

  async saveHistory({ userId, examId, patch: { section_scores: scores, ...patch } }, { session } = {}) {
    const row = jlptResults.newRow({ user: userId, exam: examId, ...patch, ...scores });
    const { id, user_id: _user, exam_id: _exam, created_at: _created, ...changes } = row;
    await db.on(session)(jlptResults.name).insert(row).onConflict(['user_id', 'exam_id']).merge(changes);
  },
});

export const jlptSubmissionRepository = createJlptSubmissionRepository();

export default jlptSubmissionRepository;
