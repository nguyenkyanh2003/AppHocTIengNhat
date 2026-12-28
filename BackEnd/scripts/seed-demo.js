import bcrypt from 'bcrypt';

import { exerciseQuestionRepository } from '../src/modules/exercise/exercise-question.repository.js';
import { exerciseSubmissionRepository } from '../src/modules/exercise/exercise-submission.repository.js';
import { POLICY_VERSION } from '../src/modules/streaks/streak-policy.js';
import { streakRepository } from '../src/modules/streaks/streak.repository.js';
import { dayKey } from '../src/modules/streaks/streak-rules.js';
import { streakService } from '../src/modules/streaks/streak.service.js';
import { database } from '../src/shared/db/database.js';
import {
  activityEvents, exercises as exerciseTable, srsCards, streakDays, users, vocabularies,
} from '../src/shared/db/tables.js';
import { unitOfWork } from '../src/shared/db/unit-of-work.js';
import { readAll, tableStore } from './content-store.js';
import {
  buildBulkProgress,
  DEMO_DUE_COUNT,
  DEMO_LEARNER_HISTORY,
  DEMO_PEERS,
  DEMO_SRS_PROGRESS,
  DEMO_USERS,
  DEMO_VOCABULARIES,
} from './demo-dataset.js';
import { buildDemoJournal, summarizeJournal } from './demo-history.js';
import { runScript } from './run-script.js';
import { SAMPLE_EXERCISES } from './sample-exercises.js';

const DAY_IN_MS = 24 * 60 * 60 * 1000;
const LEARNER = 'demo_hocvien';
const ALL_ACCOUNTS = [...DEMO_USERS, ...DEMO_PEERS];

const upsertUsers = async (accounts) => {
  const store = tableStore(users);
  const names = accounts.map((account) => account.username);
  const readIds = async () =>
    new Map((await readAll(users, { where: { TenDangNhap: names }, fields: ['TenDangNhap'] })).map((user) => [user.TenDangNhap, user._id]));
  const existing = await readIds();
  for (const account of accounts) {
    const doc = {
      TenDangNhap: account.username,
      HoTen: account.fullName,
      MatKhau: await bcrypt.hash(account.password, 10),
      Email: account.email,
      TrinhDo: account.level,
      VaiTro: account.role,
    };
    const id = existing.get(account.username);
    if (id) await store.updateById({ id, set: doc });
    else await store.create(doc);
  }
  console.log(`👤 ${accounts.length} tài khoản`);
  return readIds();
};

/**
 * Từ nhận ra theo khoá duy nhất (`word`, `hiragana`). Từ đã có giữ nguyên nghĩa và ví dụ;
 * không đụng `lesson`: liên kết từ–bài thuộc về `seed-situational-lessons.js`.
 */
const upsertVocabularies = async () => {
  const keyOf = ({ word, hiragana }) => `${word}|${hiragana}`;
  const wanted = new Set(DEMO_VOCABULARIES.map(keyOf));
  const readIds = async () =>
    new Map((await readAll(vocabularies, { where: { word: DEMO_VOCABULARIES.map((row) => row.word) }, fields: ['word', 'hiragana'] }))
      .filter((row) => wanted.has(keyOf(row)))
      .map((row) => [row.word, row._id]));
  const existing = await readIds();
  for (const row of DEMO_VOCABULARIES) if (!existing.has(row.word)) await tableStore(vocabularies).create(row);
  console.log(`📝 ${DEMO_VOCABULARIES.length} từ vựng`);
  return readIds();
};

/** Đặt thẻ đúng hộp và lịch của kịch bản demo; thẻ đã có thì đặt lại. */
const upsertCards = async (userId, cards) => {
  if (cards.length === 0) return;
  const now = Date.now();
  const rows = cards.map(({ wordId, box, streak, dueInDays }) =>
    srsCards.newRow({
      user: userId, item_type: 'Vocabulary', vocabulary: wordId, box, streak, next_review: new Date(now + dueInDays * DAY_IN_MS),
    }));
  await database.on()(srsCards.name).insert(rows)
    .onConflict(['user_id', 'vocabulary_id']).merge(['box', 'streak', 'next_review', 'updated_at']);
};

/** Thẻ SRS dựng sẵn của học viên: có thẻ quá hạn, đến hạn hôm nay và chưa tới hạn. */
const upsertLearnerCards = async (learnerId, vocabularyIds) => {
  const cards = DEMO_SRS_PROGRESS.filter((row) => vocabularyIds.has(row.word))
    .map((row) => ({ ...row, wordId: vocabularyIds.get(row.word) }));
  await upsertCards(learnerId, cards);
  console.log(`🔁 ${cards.length} thẻ SRS của học viên, ${DEMO_DUE_COUNT} thẻ đến hạn`);
};

/**
 * Thêm `count` thẻ đến hạn trên các từ N5 có sẵn, ngoài bộ 15 từ demo. Chọn
 * theo mã tăng dần (lùi `offset` từ) nên chạy lại vẫn là đúng những từ đó.
 */
const upsertBulkCards = async (userId, count, excludeIds, offset = 0) => {
  const wordIds = await database.on()(vocabularies.name).where({ level: 'N5' }).whereNotIn('id', excludeIds)
    .orderBy('id').offset(offset).limit(count).pluck('id');
  const schedule = buildBulkProgress(wordIds.length);
  await upsertCards(userId, wordIds.map((wordId, index) => ({ ...schedule[index], wordId })));
  return wordIds.length;
};

/** Bài tập mẫu có thật trong DB, theo cấp của user, kèm câu hỏi và mã đáp án. */
const sampleExercisesFor = async (levels) => {
  const rows = await readAll(exerciseTable, {
    where: { title: SAMPLE_EXERCISES.map((row) => row.exercise.title), level: levels, is_active: true },
  });
  const questions = await exerciseQuestionRepository.findByExercises(rows.map((row) => row._id));
  return rows.map((row) => ({ ...row, questions: questions.get(row._id) ?? [] }));
};

/**
 * Ghi lịch sử học của một user trong **một** transaction: event, kết quả bài
 * tập, ngày học, tóm tắt suy ra từ nhật ký và huy hiệu đạt được — dừng giữa
 * chừng thì không để lại nửa lịch sử.
 */
const seedHistory = ({ userId, username, profile, exercises }) =>
  unitOfWork.run(async ({ session }) => {
    // Khoá dòng tóm tắt trước như mọi đường ghi khác, để không giẫm lên lượt học thật.
    const current = await streakRepository.ensureSummary({ userId, session });
    const cards = await readAll(srsCards, { where: { user: userId, item_type: 'Vocabulary' }, fields: ['user'], session });
    const readDays = (status) => readAll(streakDays, { where: { user: userId, status }, fields: ['day_key'], session });
    // Chỉ ngày đã có hoạt động thật mới được giữ nguyên. Ngày `legacy` (chép từ
    // thời đăng nhập cũng tính) không chứng minh được là có học, nên được nâng
    // lên `studied` và giữ dấu nguồn, đúng như đường ghi thật làm (spec §3.2).
    const studiedBefore = await readDays('studied');
    const journal = buildDemoJournal({
      userId,
      username,
      profile,
      todayKey: dayKey(new Date()),
      cardIds: cards.map((card) => card._id),
      exercises,
      skipDays: new Set(studiedBefore.map((day) => day.day_key)),
    });

    if (journal.events.length > 0) {
      await session(activityEvents.name).insert(journal.events.map((event) => activityEvents.newRow(event)));
    }
    for (const result of journal.results) await exerciseSubmissionRepository.createResult(result, { session });
    for (const day of journal.days) {
      await streakRepository.upsertDay({
        userId,
        dayKey: day.day_key,
        status: day.status,
        origin: day.origin,
        incDirectXp: day.direct_xp,
        incReviewCount: day.review_count,
        incCorrect: day.correct_self_reports,
        incWrong: day.wrong_self_reports,
        session,
      });
    }

    // Tóm tắt suy ra lại từ **toàn bộ** nhật ký của user, kể cả hoạt động thật.
    const studied = await readDays('studied');
    const [{ total }] = await session(activityEvents.name).where({ user_id: userId }).sum({ total: 'xp_delta' });

    const summary = summarizeJournal({ studiedDays: studied.map((day) => day.day_key), totalXp: total ?? 0 });
    summary.legacy_day_count = (await readDays('legacy')).length;
    // Mốc cũ (baseline legacy) chỉ được giữ, không bị hạ.
    summary.longest_streak = Math.max(summary.longest_streak, current.longest_streak);
    if (current.tracking_started_day && current.tracking_started_day < summary.tracking_started_day) {
      summary.tracking_started_day = current.tracking_started_day;
    }
    await streakRepository.casSummary({
      userId, expectedRevision: current.revision, patch: { ...summary, policy_version: POLICY_VERSION }, session,
    });

    const awarded = await streakService.awardEarnedAchievements(userId, { session });
    return { ...journal, summary, awarded };
  });

const reportHistory = (username, { days, results, summary, awarded }) =>
  console.log(
    `   ${username.padEnd(14)} +${days.length} ngày, +${results.length} bài tập · chuỗi ${summary.current_streak}` +
      ` · ${summary.total_xp} XP · +${awarded.length} huy hiệu`,
  );

const seedHistories = async (userIds, demoWordIds) => {
  const n5 = await sampleExercisesFor(['N5']);
  const n4 = await sampleExercisesFor(['N5', 'N4']);
  if (n5.length === 0) console.log('⚠️  Chưa có bài tập mẫu — chạy seed-exercises.js để lịch sử có bài nộp.');

  // Bạn học cần thẻ SRS thật để lượt ôn trong lịch sử có chỗ trỏ tới.
  for (const [index, peer] of DEMO_PEERS.entries()) {
    await upsertBulkCards(userIds.get(peer.username), peer.cards, demoWordIds, index * 10);
  }

  console.log('📅 Lịch sử học:');
  const accounts = [
    { username: LEARNER, profile: DEMO_LEARNER_HISTORY, exercises: n5 },
    ...DEMO_PEERS.map((peer) => ({
      username: peer.username,
      profile: peer.history,
      exercises: peer.level === 'N4' ? n4 : n5,
    })),
  ];
  for (const { username, profile, exercises } of accounts) {
    const result = await seedHistory({ userId: userIds.get(username), username, profile, exercises });
    reportHistory(username, result);
  }
};

const seed = async ({ withProgress, withHistory, bulk }) => {
  const userIds = await upsertUsers(withHistory ? ALL_ACCOUNTS : DEMO_USERS);
  const vocabularyIds = await upsertVocabularies();
  const learnerId = userIds.get(LEARNER);
  const demoWordIds = [...vocabularyIds.values()];

  if (withProgress) await upsertLearnerCards(learnerId, vocabularyIds);
  if (bulk > 0) {
    const added = await upsertBulkCards(learnerId, bulk, demoWordIds);
    console.log(`🔁 ${added} thẻ N5 đến hạn cho luồng ôn nhiều đợt${added < bulk ? ` (DB chỉ có ${added} từ phù hợp)` : ''}`);
  }
  if (withHistory) await seedHistories(userIds, demoWordIds);

  console.log('\n🔑 Tài khoản kiểm thử:');
  for (const account of DEMO_USERS) {
    console.log(`   ${account.role.padEnd(5)} ${account.username} / ${account.password}`);
  }
  if (withHistory) {
    console.log(`   bạn học: ${DEMO_PEERS.map((peer) => peer.username).join(', ')} / ${DEMO_PEERS[0].password}`);
  }
};

/**
 * Xoá tài khoản demo; mọi dữ liệu học của họ mất theo nhờ khoá ngoại. Từ vựng giữ lại:
 * chúng nằm trong bộ bài chủ đề và có thể là từ của đợt nhập giáo trình.
 */
const reset = async () => {
  const removed = await database.on()(users.name)
    .whereIn('username', ALL_ACCOUNTS.map((account) => account.username)).delete();
  console.log(`🗑️  Đã xoá ${removed} tài khoản demo cùng dữ liệu học của họ.`);
};

/** `--bulk=<n>`: số nguyên dương có trần, để một lần gõ nhầm không tạo hàng nghìn thẻ. */
const bulkCount = (args) => {
  const flag = args.find((arg) => arg.startsWith('--bulk='));
  if (!flag) return 0;
  const count = Number(flag.slice('--bulk='.length));
  if (!Number.isSafeInteger(count) || count < 1 || count > 200) {
    throw new Error('--bulk phải là số nguyên từ 1 tới 200.');
  }
  return count;
};

const main = async () => {
  const args = process.argv.slice(2);
  const bulk = bulkCount(args);
  if (args.includes('--reset')) await reset();
  else {
    await seed({
      withProgress: !args.includes('--no-progress'),
      withHistory: !args.includes('--no-history'),
      bulk,
    });
  }
};

await runScript(main);
