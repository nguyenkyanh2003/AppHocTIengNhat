import assert from 'node:assert/strict';
import test from 'node:test';

import { buildSession } from '../src/modules/listening/listening-catalog.js';
import { createListeningContent } from '../src/modules/listening/listening-content.js';
import { createListeningService } from '../src/modules/listening/listening.service.js';
import { LISTENING_FIXTURE } from './listening.fixture.js';

const content = createListeningContent({ load: () => LISTENING_FIXTURE });
const UNIT = 'x05-1';

const fakeRepository = ({ progress = [] } = {}) => {
  const calls = [];
  return {
    calls,
    async progressByTrack(userId) {
      calls.push(['progressByTrack', userId]);
      return progress;
    },
    async createResult(doc, options) {
      calls.push(['createResult', doc, options]);
      return { _id: 'result-1', ...doc };
    },
  };
};

/** Submitter giả: gọi `persist` trong một "session" rồi trả như thật. */
const fakeSubmitter = () => {
  const calls = [];
  return {
    calls,
    async submit({ persist, ...args }) {
      calls.push(args);
      const { result, outcome } = await persist({ session: 'tx' });
      return { result: { ...result, xp: { awarded: outcome.passed ? 10 : 5, remaining: 0 } }, replayed: false };
    },
  };
};

const serviceWith = (options = {}) => createListeningService({ content, repository: fakeRepository(), ...options });

test('danh sách lọc theo quyển và chủ đề, kèm điểm cao nhất của người học', async () => {
  const repository = fakeRepository({ progress: [{ _id: UNIT, best_score: 88, attempts: 3, passed: true }] });
  const service = serviceWith({ repository });

  const starter = await service.listTracks({ userId: 'u1', book: 'starter' });
  assert.deepEqual(starter.map((unit) => unit.id), ['x03-1', 'x05-1', 'x05-3', 'x13-1', 'x16-1']);
  const fish = starter.find((unit) => unit.id === UNIT);
  assert.deepEqual(
    { best: fish.best_score, attempts: fish.attempts, passed: fish.passed, clips: fish.clip_count },
    { best: 88, attempts: 3, passed: true, clips: 2 },
  );
  assert.equal(starter[0].best_score, null, 'bài chưa nghe không có điểm');
  assert.ok(starter.every((unit) => !('clips' in unit)), 'danh sách không lộ lời thoại');
  assert.deepEqual(repository.calls, [['progressByTrack', 'u1']]);

  assert.deepEqual((await service.listTracks({ userId: 'u1', book: 'starter', topic: 3 })).map((unit) => unit.id), ['x05-1', 'x05-3']);
  assert.equal((await service.listTracks({ userId: 'u1' })).length, 6, 'không lọc thì đủ mọi quyển');
  assert.deepEqual(await service.listTracks({ userId: 'u1', book: 'elementary1' }), [], 'không có bài vẫn là mảng rỗng');
});

test('một lượt nghe có các đoạn, lời thoại, từ cần chú ý và câu hỏi nhưng không có đáp án', async () => {
  const session = await serviceWith({ newSeed: () => 99 }).startSession({ trackId: UNIT });

  assert.equal(session.seed, 99);
  assert.equal(session.title_vi, 'Bạn có thích cá không?');
  assert.equal(session.clips.length, 2);
  assert.equal(session.clips[1].url, '/media/listening/X_%5B05-02%5D_kiku.mp3');
  assert.deepEqual(session.clips[0].lines[1], { index: 1, speaker: 'カムラー', text: 'はい、好きです。', ruby: 'はい、{好|す}きです。' });
  assert.ok(session.keywords.some((word) => word.word === '魚' && word.reading === 'さかな'));
  assert.ok(session.questions.length >= 5);
  assert.ok(session.questions.every((item) => !('answer' in item)));
});

test('vai trong lời thoại đổi sang tiếng Việt', async () => {
  const session = await serviceWith().startSession({ trackId: 'x16-1' });
  assert.deepEqual(session.clips[0].lines.map((line) => line.speaker), ['Khách', 'Nhân viên cửa hàng', 'Khách']);
});

test('mã bài nghe không tồn tại là 404', async () => {
  for (const trackId of ['x99-1', 'y01-1', 'abc']) {
    await assert.rejects(serviceWith().startSession({ trackId }), (error) => error.status === 404, trackId);
  }
});

test('nộp bài: server sinh lại đề từ seed để chấm, lưu kết quả trong transaction', async () => {
  const repository = fakeRepository();
  const submitter = fakeSubmitter();
  const service = serviceWith({ repository, submitter, now: () => new Date('2026-12-09T08:00:00Z') });

  const unit = content.unit(UNIT);
  const questions = buildSession({ unit, pool: content.bookOf('starter'), seed: 555 });
  const answers = questions.map((item) => ({ question_id: item.id, choice: item.answer }));

  const { result } = await service.submit({ userId: 'u1', trackId: UNIT, attemptId: 'a-1', seed: 555, answers });

  assert.equal(result.score, 100);
  assert.equal(result.passed, true);
  assert.equal(result.total_questions, questions.length);
  assert.equal(result.review.length, questions.length);
  assert.deepEqual(result.xp, { awarded: 10, remaining: 0 });
  assert.deepEqual(submitter.calls, [{
    userId: 'u1', type: 'listening.submit', sourceId: UNIT, attemptId: 'a-1', payload: { trackId: UNIT, seed: 555, answers },
  }]);

  const [, doc, options] = repository.calls.find(([name]) => name === 'createResult');
  assert.deepEqual(options, { session: 'tx' });
  assert.deepEqual(doc, {
    user_id: 'u1', track_id: UNIT, book: 'starter', lesson: 5, score: 100,
    correct_count: questions.length, total_questions: questions.length, passed: true,
    completed_at: new Date('2026-12-09T08:00:00Z'),
  });
});

test('trả lời sai hết thì chưa đạt, vẫn lưu và vẫn nhận XP luyện tập', async () => {
  const submitter = fakeSubmitter();
  const service = serviceWith({ submitter });
  const questions = buildSession({ unit: content.unit(UNIT), pool: content.bookOf('starter'), seed: 3 });
  const answers = questions.map((item) => ({ question_id: item.id, choice: (item.answer + 1) % item.choices.length }));

  const { result } = await service.submit({ userId: 'u1', trackId: UNIT, attemptId: 'a-2', seed: 3, answers });
  assert.equal(result.score, 0);
  assert.equal(result.passed, false);
  assert.ok(result.review.every((row) => row.correct === false));
  assert.deepEqual(result.xp, { awarded: 5, remaining: 0 });
});

test('nộp bài nghe không tồn tại là 404, không lưu gì', async () => {
  const repository = fakeRepository();
  const service = serviceWith({ repository, submitter: fakeSubmitter() });
  await assert.rejects(
    service.submit({ userId: 'u1', trackId: 'x99-1', attemptId: 'a-3', seed: 1, answers: [{ question_id: 'q1', choice: 0 }] }),
    (error) => error.status === 404,
  );
  assert.ok(!repository.calls.some(([name]) => name === 'createResult'));
});
