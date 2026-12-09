import { randomInt } from 'node:crypto';

import { ApiError } from '../../shared/http/api-error.js';
import { attemptSubmitter } from '../streaks/attempt-submission.js';
import { buildSession, keywordsOf, publicQuestion, scoreSession, speakerLabel, summaryOf } from './listening-catalog.js';
import { listeningContent } from './listening-content.js';
import { listeningRepository } from './listening.repository.js';

/**
 * Luyện nghe: bài nghe いろどり theo quyển và chủ đề; một lượt nghe kèm câu
 * hỏi; nộp bài để chấm, lưu và cộng XP như bài tập.
 *
 * Câu hỏi sinh theo hạt giống (`seed`) từ chính lời thoại: lượt nghe trả
 * `seed` cho client, lúc nộp server sinh lại đúng bộ câu đó để chấm — không
 * lưu đề, và client không cầm đáp án trước khi nộp.
 */
export const createListeningService = ({
  content = listeningContent,
  repository = listeningRepository,
  submitter = attemptSubmitter,
  newSeed = () => randomInt(1, 2 ** 31 - 1),
  now = () => new Date(),
} = {}) => {
  /** Bài nghe [unitId] cùng các bài cùng quyển (nguồn phương án sai). */
  const loadUnit = (unitId) => {
    const unit = content.unit(unitId);
    if (!unit) throw ApiError.notFound('Không tìm thấy bài nghe.');
    return { unit, pool: content.bookOf(unit.book) };
  };

  return {
    async listTracks({ userId, book, topic }) {
      const progress = await repository.progressByTrack(userId);
      const byUnit = new Map(progress.map((row) => [row._id, row]));
      return content
        .units()
        .filter((unit) => (!book || unit.book === book) && (!topic || unit.topic === topic))
        .map((unit) => {
          const mine = byUnit.get(unit.id);
          return {
            ...summaryOf(unit),
            best_score: mine?.best_score ?? null,
            attempts: mine?.attempts ?? 0,
            passed: mine?.passed ?? false,
          };
        });
    },

    /** Một lượt nghe mới: các đoạn nghe, lời thoại để xem lại, từ cần chú ý và câu hỏi. */
    async startSession({ trackId }) {
      const { unit, pool } = loadUnit(trackId);
      const seed = newSeed();
      return {
        ...summaryOf(unit),
        keywords: keywordsOf(unit),
        clips: unit.clips.map((clip) => ({
          index: clip.index,
          code: clip.code,
          url: clip.url,
          lines: clip.lines.map((line) => ({
            index: line.index,
            speaker: line.speaker ? speakerLabel(line.speaker) : null,
            text: line.text,
            ruby: line.ruby,
          })),
        })),
        seed,
        questions: buildSession({ unit, pool, seed }).map(publicQuestion),
      };
    },

    async submit({ userId, trackId, attemptId, seed, answers }) {
      return submitter.submit({
        userId,
        type: 'listening.submit',
        sourceId: trackId,
        attemptId,
        payload: { trackId, seed, answers },
        persist: async ({ session }) => {
          const { unit, pool } = loadUnit(trackId);
          const questions = buildSession({ unit, pool, seed });
          if (questions.length === 0) throw ApiError.notFound('Bài nghe này chưa có câu hỏi.');
          const scored = scoreSession({ questions, answers });

          const saved = await repository.createResult(
            {
              user_id: userId,
              track_id: unit.id,
              book: unit.book,
              lesson: unit.lesson,
              score: scored.score,
              correct_count: scored.correctCount,
              total_questions: questions.length,
              passed: scored.passed,
              completed_at: now(),
            },
            { session },
          );

          return {
            result: {
              _id: saved._id,
              track_id: unit.id,
              score: scored.score,
              correct_count: scored.correctCount,
              total_questions: questions.length,
              passed: scored.passed,
              review: scored.review,
            },
            outcome: { passed: scored.passed },
          };
        },
      });
    },
  };
};

export const listeningService = createListeningService();

export default listeningService;
