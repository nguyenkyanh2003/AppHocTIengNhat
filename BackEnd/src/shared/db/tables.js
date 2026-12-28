import { bool, defineTable, json, jsonList, optional } from './define-table.js';

/**
 * Mọi bảng của Mixi và tên trường tương ứng. Kiểu cột, khoá ngoại và khoá duy nhất nằm ở
 * `db/schema.sql`; `tests/schema.test.js` giữ hai tệp khớp nhau.
 *
 * Tên trường giữ như API từ trước (`TenDangNhap`, `lessonId`, `user_id`), vì app đang cài
 * đọc đúng các tên đó. Tên cột thì thống nhất tiếng Anh `snake_case`.
 */

// ------------------------------------------------------------------ tài khoản

export const users = defineTable(
  'users',
  {
    TenDangNhap: 'username',
    MatKhau: optional('password_hash'),
    password_set: bool('password_set'),
    google_id: optional('google_id'),
    HoTen: 'full_name',
    Email: 'email',
    TrinhDo: 'jlpt_level',
    VaiTro: 'role',
    TrangThai: 'status',
    SoDienThoai: optional('phone'),
    AnhDaiDien: optional('avatar_url'),
    NgaySinh: optional('birth_date'),
    GioiTinh: optional('gender'),
    DiaChi: optional('address'),
    tokenVersion: 'token_version',
    notificationsEnabled: bool('notifications_enabled'),
    soundEnabled: bool('sound_enabled'),
    vibrateEnabled: bool('vibrate_enabled'),
    language: 'language',
    theme: 'theme',
    LanDangNhapCuoi: optional('last_login_at'),
  },
);

export const authSessions = defineTable('auth_sessions', {
  user: 'user_id',
  refresh_token_hash: 'refresh_token_hash',
  previous_token_hash: 'previous_token_hash',
  previous_retired_at: 'previous_retired_at',
  superseded_token_hash: 'superseded_token_hash',
  rotation: 'rotation',
  expires_at: 'expires_at',
  last_used_at: 'last_used_at',
  revoked_at: 'revoked_at',
  revoked_reason: 'revoked_reason',
});

// --------------------------------------------------------------- nội dung học

export const lessons = defineTable('lessons', {
  title: 'title',
  level: 'level',
  order: 'position',
  description: optional('description'),
  content_html: optional('content_html'),
  type: optional('type'),
  situation: 'situation',
  dialogue: jsonList('dialogue'),
  can_do_goals: jsonList('can_do_goals'),
});

export const lessonVideos = defineTable(
  'lesson_videos',
  {
    lesson: 'lesson_id',
    position: 'position',
    title: 'title',
    url: 'url',
    description: 'description',
    source: 'source',
    duration_seconds: 'duration_seconds',
    kind: 'kind',
    transcript: jsonList('transcript'),
    vocabulary: jsonList('vocabulary'),
  },
  { timestamps: false },
);

export const vocabularies = defineTable(
  'vocabularies',
  {
    lesson: optional('lesson_id'),
    word: 'word',
    hiragana: 'hiragana',
    meaning: 'meaning',
    hanviet: optional('hanviet'),
    level: optional('level'),
    word_type: optional('word_type'),
    verb_group: optional('verb_group'),
    topic: optional('topic'),
    difficulty: optional('difficulty'),
    usage_context: optional('usage_context'),
    source_lesson: optional('source_lesson'),
    audio_url: optional('audio_url'),
    image_url: optional('image_url'),
    examples: jsonList('examples'),
  },
  { timestamps: false },
);

export const kanjis = defineTable('kanjis', {
  lessonId: optional('lesson_id'),
  character: 'character',
  hanviet: optional('hanviet'),
  meaning: optional('meaning'),
  meaning_en: optional('meaning_en'),
  onyomi: jsonList('onyomi'),
  kunyomi: jsonList('kunyomi'),
  level: optional('level'),
  radical: optional('radical'),
  stroke_count: optional('stroke_count'),
  frequency: optional('frequency'),
  stroke_order_svg: optional('stroke_order_svg'),
  strokeOrderImage: optional('stroke_order_image'),
  examples: jsonList('examples'),
});

export const grammars = defineTable('grammars', {
  lesson_id: optional('lesson_id'),
  title: 'title',
  structure: 'structure',
  meaning: 'meaning',
  usage: optional('usage'),
  notes: optional('notes'),
  level: 'level',
  difficulty: 'difficulty',
  view_count: 'view_count',
  is_active: bool('is_active'),
  examples: jsonList('examples'),
});

export const news = defineTable('news', {
  title: 'title',
  description: optional('description'),
  content_html: 'content_html',
  image_url: optional('image_url'),
  audio_url: optional('audio_url'),
  source: optional('source'),
  level: optional('level'),
  views: 'views',
});

// ---------------------------------------------------------- bài tập và đề thi

export const exercises = defineTable('exercises', {
  lesson_id: 'lesson_id',
  title: 'title',
  type: 'type',
  level: 'level',
  description: optional('description'),
  time_limit: 'time_limit',
  pass_score: 'pass_score',
  total_attempts: 'total_attempts',
  is_active: bool('is_active'),
});

export const exerciseQuestions = defineTable(
  'exercise_questions',
  { exercise: 'exercise_id', position: 'position', content: 'content', explanation: optional('explanation') },
  { timestamps: false },
);

export const exerciseAnswers = defineTable(
  'exercise_answers',
  { question: 'question_id', position: 'position', content: 'content', is_correct: bool('is_correct') },
  { timestamps: false },
);

export const jlptExams = defineTable('jlpt_exams', {
  title: 'title',
  description: optional('description'),
  level: 'level',
  year: optional('exam_year'),
  month: optional('exam_month'),
  time_limit: 'time_limit',
  pass_score: 'pass_score',
  total_score: 'total_score',
  is_published: bool('is_published'),
  is_active: bool('is_active'),
});

export const jlptQuestionGroups = defineTable(
  'jlpt_question_groups',
  {
    exam: 'exam_id',
    section: 'section',
    position: 'position',
    mondai: 'mondai',
    group_content: optional('content'),
    group_image: optional('image_url'),
    group_audio: optional('audio_url'),
    transcript: optional('transcript'),
  },
  { timestamps: false },
);

export const jlptQuestions = defineTable(
  'jlpt_questions',
  {
    exam: 'exam_id',
    group: 'group_id',
    section: 'section',
    position: 'position',
    mondai: 'mondai',
    question_text: 'question_text',
    image: optional('image_url'),
    audio: optional('audio_url'),
    choices: jsonList('choices'),
    correct_answer: 'correct_answer',
    score: 'score',
    explanation: optional('explanation'),
  },
  { timestamps: false },
);

// --------------------------------------------------------- tiến độ và kết quả

export const srsCards = defineTable('srs_cards', {
  user: 'user_id',
  item_type: 'item_type',
  vocabulary: optional('vocabulary_id'),
  kanji: optional('kanji_id'),
  question: optional('question_id'),
  box: 'box',
  streak: 'streak',
  next_review: 'next_review',
});

export const lessonProgress = defineTable('lesson_progress', {
  user: 'user_id',
  lesson: 'lesson_id',
  total_vocabularies: 'total_vocabularies',
  total_grammars: 'total_grammars',
  total_kanjis: 'total_kanjis',
  is_completed: bool('is_completed'),
  completed_at: optional('completed_at'),
  last_studied_at: 'last_studied_at',
  completion_reward_state: optional('completion_reward_state'),
});

export const lessonProgressItems = defineTable(
  'lesson_progress_items',
  {
    progress: 'progress_id',
    vocabulary: optional('vocabulary_id'),
    grammar: optional('grammar_id'),
    kanji: optional('kanji_id'),
  },
  { timestamps: false },
);

export const exerciseResults = defineTable('exercise_results', {
  user_id: 'user_id',
  exercise_id: 'exercise_id',
  score: 'score',
  correct_count: 'correct_count',
  total_questions: 'total_questions',
  time_spent: 'time_spent',
  is_passed: bool('is_passed'),
  completed_at: 'completed_at',
});

export const exerciseResultAnswers = defineTable(
  'exercise_result_answers',
  {
    result: 'result_id',
    position: 'position',
    question_id: 'question_id',
    answer_id: 'answer_id',
    correct_answer_id: optional('correct_answer_id'),
    is_correct: bool('is_correct'),
  },
  { timestamps: false },
);

export const jlptResults = defineTable('jlpt_results', {
  user: 'user_id',
  exam: 'exam_id',
  score: 'score',
  max_score: optional('max_score'),
  moji_goi: 'score_moji_goi',
  bunpou: 'score_bunpou',
  dokkai: 'score_dokkai',
  choukai: 'score_choukai',
  is_passed: bool('is_passed'),
  duration: 'duration',
  user_answers: jsonList('user_answers'),
  taken_at: 'taken_at',
});

export const listeningResults = defineTable('listening_results', {
  user_id: 'user_id',
  track_id: 'track_id',
  book: 'book',
  lesson: 'lesson',
  score: 'score',
  correct_count: 'correct_count',
  total_questions: 'total_questions',
  passed: bool('passed'),
  completed_at: 'completed_at',
});

// --------------------------------------------- hoạt động, chuỗi ngày, huy hiệu

export const activityEvents = defineTable('activity_events', {
  user: 'user_id',
  event_key: 'event_key',
  type: 'type',
  source_id: optional('source_id'),
  occurred_at: 'occurred_at',
  day_key: 'day_key',
  xp_delta: 'xp_delta',
  reason: optional('reason'),
  counts_as_study: bool('counts_as_study'),
  policy_version: 'policy_version',
  receipt: optional(json('receipt')),
});

export const userStreaks = defineTable('user_streaks', {
  user: 'user_id',
  current_streak: 'current_streak',
  longest_streak: 'longest_streak',
  last_activity_date: 'last_activity_date',
  last_activity_day: 'last_activity_day',
  freezes_available: 'freezes_available',
  total_xp: 'total_xp',
  level: 'level',
  total_active_days: 'total_active_days',
  legacy_day_count: 'legacy_day_count',
  tracking_started_day: 'tracking_started_day',
  policy_version: 'policy_version',
  revision: 'revision',
});

export const streakDays = defineTable('streak_days', {
  user: 'user_id',
  day_key: 'day_key',
  status: 'status',
  origin: 'origin',
  direct_xp: 'direct_xp',
  review_count: 'review_count',
  correct_self_reports: 'correct_self_reports',
  wrong_self_reports: 'wrong_self_reports',
});

export const streakSettings = defineTable('streak_settings', {
  user: 'user_id',
  daily_goal_xp: 'daily_goal_xp',
  previous_goal_xp: 'previous_goal_xp',
  goal_effective_from: 'goal_effective_from',
  reminder_enabled: bool('reminder_enabled'),
  reminder_time: 'reminder_time',
  revision: 'revision',
});

export const achievements = defineTable('achievements', {
  name: 'name',
  name_vi: 'name_vi',
  description: 'description',
  description_vi: 'description_vi',
  icon: 'icon',
  category: 'category',
  requirement_type: 'requirement_type',
  requirement_value: 'requirement_value',
  xp_reward: 'xp_reward',
  rarity: 'rarity',
  is_active: bool('is_active'),
});

export const userAchievements = defineTable('user_achievements', {
  user: 'user_id',
  achievement: 'achievement_id',
  progress: 'progress',
  is_completed: bool('is_completed'),
  earned_at: 'earned_at',
});

// ------------------------------------------------------ tiện ích của người học

export const learningGoals = defineTable('learning_goals', {
  user: 'user_id',
  type: 'type',
  title: 'title',
  target: 'target',
  deadline: 'deadline',
  completed_at: 'completed_at',
});

export const flashcardDecks = defineTable(
  'flashcard_decks',
  {
    user: 'user_id',
    parent: 'parent_id',
    title: 'title',
    description: optional('description'),
    is_public: bool('is_public'),
    tags: jsonList('tags'),
    category: 'category',
    level: optional('level'),
    study_count: 'study_count',
    favorite_count: 'favorite_count',
    created_at: 'created_at',
    updated_at: 'updated_at',
  },
  { timestamps: false },
);

export const flashcards = defineTable(
  'flashcards',
  {
    deck: 'deck_id',
    order: 'position',
    front: 'front',
    back: 'back',
    front_subtext: optional('front_subtext'),
    back_subtext: optional('back_subtext'),
    image_url: optional('image_url'),
    audio_url: optional('audio_url'),
    created_at: 'created_at',
  },
  { timestamps: false },
);

export const notebooks = defineTable('notebooks', {
  user_id: 'user_id',
  title: 'title',
  content: 'content',
  type: 'type',
  tags: jsonList('tags'),
});

export const notifications = defineTable('notifications', {
  recipient: 'recipient_id',
  sender: 'sender_id',
  type: 'type',
  title: 'title',
  message: 'message',
  data: json('data', {}),
  is_read: bool('is_read'),
  read_at: 'read_at',
});

export const reports = defineTable('reports', {
  user_id: 'user_id',
  type: 'type',
  related_id: optional('related_id'),
  related_type: optional('related_type'),
  title: 'title',
  description: 'description',
  priority: 'priority',
  status: 'status',
  admin_response: optional('admin_response'),
  resolved_at: optional('resolved_at'),
});

export const transactions = defineTable('transactions', {
  user: 'user_id',
  type: 'type',
  amount: 'amount',
  currency: 'currency',
  description: optional('description'),
  status: 'status',
  payment_method: 'payment_method',
  payment_ref_id: optional('payment_ref_id'),
  package_id: optional('package_id'),
  notes: optional('notes'),
  metadata: optional(json('metadata')),
});

/** Mọi bảng có trường riêng, bảng cha đứng trước bảng con: ghi theo thứ tự này thì khoá ngoại luôn có đích. */
export const TABLES = Object.freeze([
  users, authSessions, lessons, lessonVideos, vocabularies, kanjis, grammars, news, exercises,
  exerciseQuestions, exerciseAnswers, jlptExams, jlptQuestionGroups, jlptQuestions, srsCards, lessonProgress,
  lessonProgressItems, exerciseResults, exerciseResultAnswers, jlptResults, listeningResults, activityEvents,
  userStreaks, streakDays, streakSettings, achievements, userAchievements, learningGoals, flashcardDecks,
  flashcards, notebooks, notifications, reports, transactions,
]);

/** Bảng nối n–n chỉ có khoá, không có trường riêng nên không cần khai báo cột. */
export const LINK_TABLES = Object.freeze(['lesson_vocabularies', 'lesson_kanjis', 'lesson_grammars', 'grammar_relations']);

/** Bảng bài học – nội dung theo từng loại nội dung. */
export const LESSON_LINKS = Object.freeze({
  vocabulary: { table: 'lesson_vocabularies', column: 'vocabulary_id' },
  kanji: { table: 'lesson_kanjis', column: 'kanji_id' },
  grammar: { table: 'lesson_grammars', column: 'grammar_id' },
});
