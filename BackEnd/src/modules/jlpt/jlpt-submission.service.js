import { ApiError } from '../../shared/http/api-error.js';
import { attemptSubmitter } from '../streaks/attempt-submission.js';
import { scaleJlptScore } from './jlpt-scale.js';
import { scoreExamAnswers } from './jlpt-scoring.service.js';
import { jlptSubmissionRepository } from './jlpt-submission.repository.js';

/**
 * Nộp đề JLPT: chấm, lưu kết quả gần nhất, ghi hoạt động học — trong một lượt
 * thi có định danh.
 *
 * Bản cũ không cộng XP cho việc thi (chỉ `upsert` một document streak rỗng với
 * trường `xp` không có trong schema), nên thi xong không được ghi nhận gì.
 *
 * Đỗ/trượt tính trên thang 180 của kỳ thi thật, có điểm sàn từng phần (xem
 * `jlpt-scale.js`), không còn so điểm thô với `pass_score` của đề.
 */

export const createJlptSubmissionService = ({
  repository = jlptSubmissionRepository,
  submitter = attemptSubmitter,
  score = scoreExamAnswers,
  scale = scaleJlptScore,
  now = () => new Date(),
} = {}) => ({
  async submit({ userId, examId, attemptId, answers, timeSpent }) {
    return submitter.submit({
      userId,
      type: 'jlpt.submit',
      sourceId: examId,
      attemptId,
      payload: { examId: String(examId), answers },
      persist: async ({ session }) => {
        const exam = await repository.findExam(examId, { session });
        if (!exam || !exam.is_published || !exam.is_active) {
          throw ApiError.notFound('Đề thi không tồn tại.');
        }

        const scored = score({ sections: exam.sections, rawAnswers: answers });
        const scaled = scale({ level: exam.level, sections: exam.sections, sectionScores: scored.sectionScores });
        const isPassed = scaled.passed;
        const duration = timeSpent ?? exam.time_limit * 60;

        await repository.saveHistory(
          {
            userId,
            examId,
            patch: {
              score: scaled.total,
              max_score: scaled.max,
              is_passed: isPassed,
              duration,
              section_scores: {
                moji_goi: scored.sectionScores.moji_goi,
                bunpou: scored.sectionScores.bunpou,
                dokkai: scored.sectionScores.dokkai,
                choukai: scored.sectionScores.choukai,
              },
              user_answers: scored.answerDetails.map((detail) => ({
                question_id: detail.questionId,
                user_choice: detail.userChoice,
                is_correct: detail.isCorrect,
                section: detail.section,
                question_index: detail.questionIndex,
                group_index: detail.groupIndex,
              })),
              taken_at: now(),
            },
          },
          { session },
        );

        return {
          result: {
            passed: isPassed,
            total_score: scaled.total,
            max_score: scaled.max,
            pass_mark: scaled.pass_mark,
            complete: scaled.complete,
            parts: scaled.parts.map(({ key, label, score: partScore, max, min, available, reached_min }) => ({
              key,
              label,
              score: partScore,
              max,
              min,
              available,
              reached_min,
            })),
            raw_score: scored.totalScore,
            section_scores: { ...scored.sectionScores },
            duration,
          },
          outcome: { passed: isPassed },
        };
      },
    });
  },
});

export const jlptSubmissionService = createJlptSubmissionService();

export default jlptSubmissionService;
