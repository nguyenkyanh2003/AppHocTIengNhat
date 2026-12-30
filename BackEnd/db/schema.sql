-- Lược đồ MySQL của Mixi: 38 bảng. Nạp bằng `npm run db:schema`.
-- Quy ước: id là mã 24 ký tự hex tăng dần theo lúc tạo (API trả ra là _id), giờ lưu theo UTC, bảng số nhiều, cột snake_case.
-- utf8mb4_bin: phân biệt ひらがな/カタカナ và dấu; collation mặc định của MySQL coi はし và ハシ là một.

SET NAMES utf8mb4;

-- ============================ 1. Tài khoản ============================

CREATE TABLE users (
  id                    CHAR(24) PRIMARY KEY,
  username              VARCHAR(100) NOT NULL,
  password_hash         VARCHAR(100) NULL,
  password_set          BOOLEAN NOT NULL DEFAULT TRUE,
  google_id             VARCHAR(64) NULL,
  full_name             VARCHAR(200) NOT NULL,
  email                 VARCHAR(254) NOT NULL,
  jlpt_level            ENUM('N5','N4','N3','N2','N1') NOT NULL DEFAULT 'N5',
  role                  ENUM('user','admin') NOT NULL DEFAULT 'user',
  status                ENUM('active','inactive','locked','banned') NOT NULL DEFAULT 'active',
  phone                 VARCHAR(30) NULL,
  avatar_url            VARCHAR(500) NULL,
  birth_date            DATE NULL,
  gender                ENUM('Nam','Nữ','Khác') NULL,
  address               VARCHAR(500) NULL,
  token_version         INT NOT NULL DEFAULT 0,
  notifications_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  sound_enabled         BOOLEAN NOT NULL DEFAULT TRUE,
  vibrate_enabled       BOOLEAN NOT NULL DEFAULT TRUE,
  language              ENUM('vi','en','ja') NOT NULL DEFAULT 'vi',
  theme                 ENUM('light','dark','auto') NOT NULL DEFAULT 'light',
  last_login_at         DATETIME(3) NULL,
  created_at            DATETIME(3) NOT NULL,
  updated_at            DATETIME(3) NOT NULL,
  UNIQUE KEY uq_users_username (username),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_google (google_id)
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE auth_sessions (
  id                    CHAR(24) PRIMARY KEY,
  user_id               CHAR(24) NOT NULL,
  refresh_token_hash    VARCHAR(128) NOT NULL,
  previous_token_hash   VARCHAR(128) NULL,
  previous_retired_at   DATETIME(3) NULL,
  superseded_token_hash VARCHAR(128) NULL,
  rotation              INT NOT NULL DEFAULT 0,
  expires_at            DATETIME(3) NOT NULL,
  last_used_at          DATETIME(3) NULL,
  revoked_at            DATETIME(3) NULL,
  revoked_reason        ENUM('logout','password_changed','reuse_detected','account_inactive') NULL,
  created_at            DATETIME(3) NOT NULL,
  updated_at            DATETIME(3) NOT NULL,
  UNIQUE KEY uq_sessions_token (refresh_token_hash),
  KEY ix_sessions_previous (previous_token_hash),
  KEY ix_sessions_superseded (superseded_token_hash),
  KEY ix_sessions_expires (expires_at),
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- ============================ 2. Nội dung học ============================

CREATE TABLE lessons (
  id           CHAR(24) PRIMARY KEY,
  title        VARCHAR(300) NOT NULL,
  level        ENUM('N5','N4','N3','N2','N1') NOT NULL,
  position     INT NOT NULL DEFAULT 1,
  description  TEXT NULL,
  content_html MEDIUMTEXT NULL,
  type         VARCHAR(100) NULL,
  situation    VARCHAR(50) NULL,
  dialogue     JSON NOT NULL,
  can_do_goals JSON NOT NULL,
  created_at   DATETIME(3) NOT NULL,
  updated_at   DATETIME(3) NOT NULL,
  UNIQUE KEY uq_lessons_title (title),
  KEY ix_lessons_level (level, position),
  KEY ix_lessons_situation (situation)
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE lesson_videos (
  id               CHAR(24) PRIMARY KEY,
  lesson_id        CHAR(24) NOT NULL,
  position         INT NOT NULL,
  title            VARCHAR(300) NOT NULL,
  url              VARCHAR(500) NOT NULL,
  description      TEXT NULL,
  source           VARCHAR(300) NULL,
  duration_seconds DOUBLE NULL,
  kind             ENUM('scene','review') NOT NULL DEFAULT 'scene',
  transcript       JSON NOT NULL,
  vocabulary       JSON NOT NULL,
  UNIQUE KEY uq_videos_position (lesson_id, position),
  CONSTRAINT fk_videos_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE vocabularies (
  id            CHAR(24) PRIMARY KEY,
  lesson_id     CHAR(24) NULL,
  word          VARCHAR(100) NOT NULL,
  hiragana      VARCHAR(100) NOT NULL,
  meaning       TEXT NOT NULL,
  hanviet       VARCHAR(200) NULL,
  level         ENUM('N5','N4','N3','N2','N1') NULL,
  word_type     VARCHAR(50) NULL,
  verb_group    TINYINT NULL,
  topic         VARCHAR(50) NULL,
  difficulty    TINYINT NULL,
  usage_context TEXT NULL,
  source_lesson VARCHAR(200) NULL,
  audio_url     VARCHAR(500) NULL,
  image_url     VARCHAR(500) NULL,
  examples      JSON NOT NULL,
  UNIQUE KEY uq_vocabularies_word (word, hiragana),
  KEY ix_vocabularies_level (level),
  KEY ix_vocabularies_topic (topic),
  KEY ix_vocabularies_type (word_type),
  CONSTRAINT fk_vocabularies_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE kanjis (
  id               CHAR(24) PRIMARY KEY,
  lesson_id        CHAR(24) NULL,
  `character`      VARCHAR(10) NOT NULL,
  hanviet          VARCHAR(200) NULL,
  meaning          TEXT NULL,
  meaning_en       TEXT NULL,
  onyomi           JSON NOT NULL,
  kunyomi          JSON NOT NULL,
  level            ENUM('N5','N4','N3','N2','N1') NULL,
  radical          SMALLINT NULL,
  stroke_count     SMALLINT NULL,
  frequency        INT NULL,
  stroke_order_svg MEDIUMTEXT NULL,
  stroke_order_image VARCHAR(500) NULL,
  examples         JSON NOT NULL,
  created_at       DATETIME(3) NOT NULL,
  updated_at       DATETIME(3) NOT NULL,
  UNIQUE KEY uq_kanjis_character (`character`),
  KEY ix_kanjis_level (level),
  KEY ix_kanjis_radical (radical, level),
  CONSTRAINT fk_kanjis_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE grammars (
  id         CHAR(24) PRIMARY KEY,
  lesson_id  CHAR(24) NULL,
  title      VARCHAR(200) NOT NULL,
  structure  TEXT NOT NULL,
  meaning    TEXT NOT NULL,
  `usage`    TEXT NULL,
  notes      TEXT NULL,
  level      ENUM('N5','N4','N3','N2','N1') NOT NULL,
  difficulty TINYINT NOT NULL DEFAULT 3,
  view_count INT NOT NULL DEFAULT 0,
  is_active  BOOLEAN NOT NULL DEFAULT TRUE,
  examples   JSON NOT NULL,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uq_grammars_title (level, title),
  KEY ix_grammars_active (level, is_active),
  CONSTRAINT fk_grammars_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE grammar_relations (
  grammar_id CHAR(24) NOT NULL,
  related_id CHAR(24) NOT NULL,
  PRIMARY KEY (grammar_id, related_id),
  CONSTRAINT fk_relations_grammar FOREIGN KEY (grammar_id) REFERENCES grammars (id) ON DELETE CASCADE,
  CONSTRAINT fk_relations_related FOREIGN KEY (related_id) REFERENCES grammars (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- Một từ xuất hiện ở nhiều bài (hiện có 22 từ, 65 mẫu ngữ pháp như vậy) nên cần bảng nối n-n.
CREATE TABLE lesson_vocabularies (
  lesson_id     CHAR(24) NOT NULL,
  vocabulary_id CHAR(24) NOT NULL,
  position      INT NOT NULL,
  PRIMARY KEY (lesson_id, vocabulary_id),
  CONSTRAINT fk_lv_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE CASCADE,
  CONSTRAINT fk_lv_vocabulary FOREIGN KEY (vocabulary_id) REFERENCES vocabularies (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE lesson_kanjis (
  lesson_id CHAR(24) NOT NULL,
  kanji_id  CHAR(24) NOT NULL,
  position  INT NOT NULL,
  PRIMARY KEY (lesson_id, kanji_id),
  CONSTRAINT fk_lk_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE CASCADE,
  CONSTRAINT fk_lk_kanji FOREIGN KEY (kanji_id) REFERENCES kanjis (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE lesson_grammars (
  lesson_id  CHAR(24) NOT NULL,
  grammar_id CHAR(24) NOT NULL,
  position   INT NOT NULL,
  PRIMARY KEY (lesson_id, grammar_id),
  CONSTRAINT fk_lg_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE CASCADE,
  CONSTRAINT fk_lg_grammar FOREIGN KEY (grammar_id) REFERENCES grammars (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE news (
  id           CHAR(24) PRIMARY KEY,
  title        VARCHAR(300) NOT NULL,
  description  TEXT NULL,
  content_html MEDIUMTEXT NOT NULL,
  image_url    VARCHAR(500) NULL,
  audio_url    VARCHAR(500) NULL,
  source       VARCHAR(300) NULL,
  level        ENUM('N5','N4','N3','N2','N1') NULL,
  views        INT NOT NULL DEFAULT 0,
  created_at   DATETIME(3) NOT NULL,
  updated_at   DATETIME(3) NOT NULL,
  KEY ix_news_level (level, created_at)
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- ============================ 3. Bài tập và đề thi ============================

CREATE TABLE exercises (
  id             CHAR(24) PRIMARY KEY,
  lesson_id      CHAR(24) NOT NULL,
  title          VARCHAR(200) NOT NULL,
  type           ENUM('Từ vựng','Ngữ pháp','Kanji','Tổng hợp') NOT NULL DEFAULT 'Tổng hợp',
  level          ENUM('N5','N4','N3','N2','N1') NOT NULL,
  description    TEXT NULL,
  time_limit     INT NOT NULL DEFAULT 0,
  pass_score     TINYINT NOT NULL DEFAULT 60,
  total_attempts INT NOT NULL DEFAULT 0,
  is_active      BOOLEAN NOT NULL DEFAULT TRUE,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  UNIQUE KEY uq_exercises_title (lesson_id, title),
  KEY ix_exercises_level (level, is_active),
  CONSTRAINT fk_exercises_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE exercise_questions (
  id          CHAR(24) PRIMARY KEY,
  exercise_id CHAR(24) NOT NULL,
  position    INT NOT NULL,
  content     TEXT NOT NULL,
  explanation TEXT NULL,
  KEY ix_questions_exercise (exercise_id, position),
  CONSTRAINT fk_questions_exercise FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE exercise_answers (
  id          CHAR(24) PRIMARY KEY,
  question_id CHAR(24) NOT NULL,
  position    INT NOT NULL,
  content     VARCHAR(500) NOT NULL,
  is_correct  BOOLEAN NOT NULL DEFAULT FALSE,
  KEY ix_answers_question (question_id, position),
  CONSTRAINT fk_answers_question FOREIGN KEY (question_id) REFERENCES exercise_questions (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE jlpt_exams (
  id           CHAR(24) PRIMARY KEY,
  title        VARCHAR(300) NOT NULL,
  description  TEXT NULL,
  level        ENUM('N5','N4','N3','N2','N1') NOT NULL,
  exam_year    SMALLINT NULL,
  exam_month   TINYINT NULL,
  time_limit   INT NOT NULL DEFAULT 105,
  pass_score   INT NOT NULL DEFAULT 90,
  total_score  INT NOT NULL DEFAULT 180,
  is_published BOOLEAN NOT NULL DEFAULT FALSE,
  is_active    BOOLEAN NOT NULL DEFAULT TRUE,
  created_at   DATETIME(3) NOT NULL,
  updated_at   DATETIME(3) NOT NULL,
  UNIQUE KEY uq_exams_title (title),
  KEY ix_exams_level (level, is_published)
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- Mỗi nhóm là một đoạn đọc hoặc một đoạn nghe dùng chung cho vài câu.
CREATE TABLE jlpt_question_groups (
  id         CHAR(24) PRIMARY KEY,
  exam_id    CHAR(24) NOT NULL,
  section    ENUM('dokkai','choukai') NOT NULL,
  position   INT NOT NULL,
  mondai     INT NOT NULL,
  content    MEDIUMTEXT NULL,
  image_url  VARCHAR(500) NULL,
  audio_url  VARCHAR(500) NULL,
  transcript MEDIUMTEXT NULL,
  UNIQUE KEY uq_groups_position (exam_id, section, position),
  CONSTRAINT fk_groups_exam FOREIGN KEY (exam_id) REFERENCES jlpt_exams (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE jlpt_questions (
  id             CHAR(24) PRIMARY KEY,
  exam_id        CHAR(24) NOT NULL,
  group_id       CHAR(24) NULL,
  section        ENUM('moji_goi','bunpou','dokkai','choukai') NOT NULL,
  position       INT NOT NULL,
  mondai         INT NOT NULL,
  question_text  TEXT NOT NULL,
  image_url      VARCHAR(500) NULL,
  audio_url      VARCHAR(500) NULL,
  choices        JSON NOT NULL,
  correct_answer TINYINT NOT NULL,
  score          DOUBLE NOT NULL DEFAULT 1,
  explanation    TEXT NULL,
  UNIQUE KEY uq_jlpt_questions_position (exam_id, section, position),
  CONSTRAINT fk_jlpt_questions_exam FOREIGN KEY (exam_id) REFERENCES jlpt_exams (id) ON DELETE CASCADE,
  CONSTRAINT fk_jlpt_questions_group FOREIGN KEY (group_id) REFERENCES jlpt_question_groups (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- ============================ 4. Tiến độ và kết quả ============================

-- Thẻ ôn trỏ tới đúng một trong ba loại nội dung, mỗi loại có khóa ngoại riêng.
-- `item_valid` là cột MySQL tự tính, không lưu và không ghi được; CHECK đọc qua cột này vì
-- TiDB không cho CHECK nhắc thẳng tới cột khóa ngoại.
CREATE TABLE srs_cards (
  id            CHAR(24) PRIMARY KEY,
  user_id       CHAR(24) NOT NULL,
  item_type     ENUM('Vocabulary','Kanji','ExerciseQuestion') NOT NULL,
  vocabulary_id CHAR(24) NULL,
  kanji_id      CHAR(24) NULL,
  question_id   CHAR(24) NULL,
  box           TINYINT NOT NULL DEFAULT 1,
  streak        INT NOT NULL DEFAULT 0,
  next_review   DATETIME(3) NOT NULL,
  created_at    DATETIME(3) NOT NULL,
  updated_at    DATETIME(3) NOT NULL,
  item_valid    BOOLEAN AS (
    (item_type = 'Vocabulary') = (vocabulary_id IS NOT NULL)
    AND (item_type = 'Kanji') = (kanji_id IS NOT NULL)
    AND (item_type = 'ExerciseQuestion') = (question_id IS NOT NULL)
  ) VIRTUAL,
  UNIQUE KEY uq_cards_vocabulary (user_id, vocabulary_id),
  UNIQUE KEY uq_cards_kanji (user_id, kanji_id),
  UNIQUE KEY uq_cards_question (user_id, question_id),
  KEY ix_cards_due (user_id, next_review, id),
  CONSTRAINT ck_cards_box CHECK (box BETWEEN 1 AND 5),
  CONSTRAINT ck_cards_one_item CHECK (item_valid = 1),
  CONSTRAINT fk_cards_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_cards_vocabulary FOREIGN KEY (vocabulary_id) REFERENCES vocabularies (id) ON DELETE RESTRICT,
  CONSTRAINT fk_cards_kanji FOREIGN KEY (kanji_id) REFERENCES kanjis (id) ON DELETE RESTRICT,
  CONSTRAINT fk_cards_question FOREIGN KEY (question_id) REFERENCES exercise_questions (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE lesson_progress (
  id                      CHAR(24) PRIMARY KEY,
  user_id                 CHAR(24) NOT NULL,
  lesson_id               CHAR(24) NOT NULL,
  total_vocabularies      INT NOT NULL DEFAULT 0,
  total_grammars          INT NOT NULL DEFAULT 0,
  total_kanjis            INT NOT NULL DEFAULT 0,
  is_completed            BOOLEAN NOT NULL DEFAULT FALSE,
  completed_at            DATETIME(3) NULL,
  last_studied_at         DATETIME(3) NOT NULL,
  completion_reward_state ENUM('pending','granted') NULL,
  created_at              DATETIME(3) NOT NULL,
  updated_at              DATETIME(3) NOT NULL,
  UNIQUE KEY uq_progress_lesson (user_id, lesson_id),
  CONSTRAINT fk_progress_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_progress_lesson FOREIGN KEY (lesson_id) REFERENCES lessons (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE lesson_progress_items (
  id            CHAR(24) PRIMARY KEY,
  progress_id   CHAR(24) NOT NULL,
  vocabulary_id CHAR(24) NULL,
  grammar_id    CHAR(24) NULL,
  kanji_id      CHAR(24) NULL,
  item_count    TINYINT AS (
    (vocabulary_id IS NOT NULL) + (grammar_id IS NOT NULL) + (kanji_id IS NOT NULL)
  ) VIRTUAL,
  UNIQUE KEY uq_items_vocabulary (progress_id, vocabulary_id),
  UNIQUE KEY uq_items_grammar (progress_id, grammar_id),
  UNIQUE KEY uq_items_kanji (progress_id, kanji_id),
  CONSTRAINT ck_items_one CHECK (item_count = 1),
  CONSTRAINT fk_items_progress FOREIGN KEY (progress_id) REFERENCES lesson_progress (id) ON DELETE CASCADE,
  CONSTRAINT fk_items_vocabulary FOREIGN KEY (vocabulary_id) REFERENCES vocabularies (id) ON DELETE CASCADE,
  CONSTRAINT fk_items_grammar FOREIGN KEY (grammar_id) REFERENCES grammars (id) ON DELETE CASCADE,
  CONSTRAINT fk_items_kanji FOREIGN KEY (kanji_id) REFERENCES kanjis (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE exercise_results (
  id              CHAR(24) PRIMARY KEY,
  user_id         CHAR(24) NOT NULL,
  exercise_id     CHAR(24) NOT NULL,
  score           DOUBLE NOT NULL,
  correct_count   INT NOT NULL,
  total_questions INT NOT NULL,
  time_spent      INT NOT NULL DEFAULT 0,
  is_passed       BOOLEAN NOT NULL,
  completed_at    DATETIME(3) NOT NULL,
  created_at      DATETIME(3) NOT NULL,
  updated_at      DATETIME(3) NOT NULL,
  KEY ix_results_user (user_id, completed_at),
  CONSTRAINT fk_results_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_results_exercise FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- Câu hỏi bị quản trị viên xóa thì bài làm cũ vẫn còn điểm, chỉ mất liên kết tới câu.
CREATE TABLE exercise_result_answers (
  id                CHAR(24) PRIMARY KEY,
  result_id         CHAR(24) NOT NULL,
  position          INT NOT NULL,
  question_id       CHAR(24) NULL,
  answer_id         CHAR(24) NULL,
  correct_answer_id CHAR(24) NULL,
  is_correct        BOOLEAN NOT NULL,
  UNIQUE KEY uq_result_answers_position (result_id, position),
  CONSTRAINT fk_ra_result FOREIGN KEY (result_id) REFERENCES exercise_results (id) ON DELETE CASCADE,
  CONSTRAINT fk_ra_question FOREIGN KEY (question_id) REFERENCES exercise_questions (id) ON DELETE SET NULL,
  CONSTRAINT fk_ra_answer FOREIGN KEY (answer_id) REFERENCES exercise_answers (id) ON DELETE SET NULL,
  CONSTRAINT fk_ra_correct FOREIGN KEY (correct_answer_id) REFERENCES exercise_answers (id) ON DELETE SET NULL
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE jlpt_results (
  id             CHAR(24) PRIMARY KEY,
  user_id        CHAR(24) NOT NULL,
  exam_id        CHAR(24) NOT NULL,
  score          DOUBLE NOT NULL,
  max_score      DOUBLE NULL,
  score_moji_goi DOUBLE NOT NULL DEFAULT 0,
  score_bunpou   DOUBLE NOT NULL DEFAULT 0,
  score_dokkai   DOUBLE NOT NULL DEFAULT 0,
  score_choukai  DOUBLE NOT NULL DEFAULT 0,
  is_passed      BOOLEAN NOT NULL,
  duration       INT NOT NULL DEFAULT 0,
  user_answers   JSON NOT NULL,
  taken_at       DATETIME(3) NOT NULL,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  UNIQUE KEY uq_jlpt_results_exam (user_id, exam_id),
  CONSTRAINT fk_jlpt_results_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_jlpt_results_exam FOREIGN KEY (exam_id) REFERENCES jlpt_exams (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE listening_results (
  id              CHAR(24) PRIMARY KEY,
  user_id         CHAR(24) NOT NULL,
  track_id        VARCHAR(100) NOT NULL,
  book            ENUM('starter','elementary1','elementary2') NOT NULL,
  lesson          INT NOT NULL,
  score           DOUBLE NOT NULL,
  correct_count   INT NOT NULL,
  total_questions INT NOT NULL,
  passed          BOOLEAN NOT NULL,
  completed_at    DATETIME(3) NOT NULL,
  created_at      DATETIME(3) NOT NULL,
  updated_at      DATETIME(3) NOT NULL,
  KEY ix_listening_track (user_id, track_id),
  CONSTRAINT fk_listening_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- ============================ 5. Hoạt động, chuỗi ngày, thành tích ============================

CREATE TABLE activity_events (
  id              CHAR(24) PRIMARY KEY,
  user_id         CHAR(24) NOT NULL,
  event_key       VARCHAR(200) NOT NULL,
  type            VARCHAR(50) NOT NULL,
  source_id       VARCHAR(100) NULL,
  occurred_at     DATETIME(3) NOT NULL,
  day_key         CHAR(10) NOT NULL,
  xp_delta        INT NOT NULL DEFAULT 0,
  reason          VARCHAR(300) NULL,
  counts_as_study BOOLEAN NOT NULL DEFAULT FALSE,
  policy_version  VARCHAR(50) NOT NULL,
  receipt         JSON NULL,
  created_at      DATETIME(3) NOT NULL,
  updated_at      DATETIME(3) NOT NULL,
  UNIQUE KEY uq_events_key (user_id, event_key),
  KEY ix_events_time (user_id, occurred_at, id),
  KEY ix_events_source (user_id, type, source_id),
  KEY ix_events_day (day_key),
  CONSTRAINT fk_events_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE user_streaks (
  id                   CHAR(24) PRIMARY KEY,
  user_id              CHAR(24) NOT NULL,
  current_streak       INT NOT NULL DEFAULT 0,
  longest_streak       INT NOT NULL DEFAULT 0,
  last_activity_date   DATETIME(3) NULL,
  last_activity_day    CHAR(10) NULL,
  freezes_available    TINYINT NOT NULL DEFAULT 0,
  total_xp             INT NOT NULL DEFAULT 0,
  level                INT NOT NULL DEFAULT 1,
  total_active_days    INT NOT NULL DEFAULT 0,
  legacy_day_count     INT NOT NULL DEFAULT 0,
  tracking_started_day CHAR(10) NULL,
  policy_version       VARCHAR(50) NULL,
  revision             INT NOT NULL DEFAULT 0,
  created_at           DATETIME(3) NOT NULL,
  updated_at           DATETIME(3) NOT NULL,
  UNIQUE KEY uq_streaks_user (user_id),
  KEY ix_streaks_rank (total_xp, current_streak),
  CONSTRAINT fk_streaks_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE streak_days (
  id                   CHAR(24) PRIMARY KEY,
  user_id              CHAR(24) NOT NULL,
  day_key              CHAR(10) NOT NULL,
  status               ENUM('studied','frozen','legacy') NOT NULL,
  origin               ENUM('activity','legacy_unverified') NOT NULL DEFAULT 'activity',
  direct_xp            INT NOT NULL DEFAULT 0,
  review_count         INT NOT NULL DEFAULT 0,
  correct_self_reports INT NOT NULL DEFAULT 0,
  wrong_self_reports   INT NOT NULL DEFAULT 0,
  created_at           DATETIME(3) NOT NULL,
  updated_at           DATETIME(3) NOT NULL,
  UNIQUE KEY uq_days_day (user_id, day_key),
  CONSTRAINT fk_days_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE streak_settings (
  id                  CHAR(24) PRIMARY KEY,
  user_id             CHAR(24) NOT NULL,
  daily_goal_xp       INT NOT NULL DEFAULT 20,
  previous_goal_xp    INT NULL,
  goal_effective_from CHAR(10) NULL,
  reminder_enabled    BOOLEAN NOT NULL DEFAULT FALSE,
  reminder_time       CHAR(5) NOT NULL DEFAULT '20:00',
  revision            INT NOT NULL DEFAULT 0,
  created_at          DATETIME(3) NOT NULL,
  updated_at          DATETIME(3) NOT NULL,
  UNIQUE KEY uq_streak_settings_user (user_id),
  CONSTRAINT fk_streak_settings_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE achievements (
  id                CHAR(24) PRIMARY KEY,
  name              VARCHAR(200) NOT NULL,
  name_vi           VARCHAR(200) NOT NULL,
  description       VARCHAR(500) NOT NULL,
  description_vi    VARCHAR(500) NOT NULL,
  icon              VARCHAR(200) NOT NULL,
  category          ENUM('vocabulary','grammar','kanji','lesson','streak','xp','practice') NOT NULL,
  requirement_type  ENUM('count','streak','xp','completion') NOT NULL,
  requirement_value INT NOT NULL,
  xp_reward         INT NOT NULL DEFAULT 100,
  rarity            ENUM('common','rare','epic','legendary') NOT NULL DEFAULT 'common',
  is_active         BOOLEAN NOT NULL DEFAULT TRUE,
  created_at        DATETIME(3) NOT NULL,
  updated_at        DATETIME(3) NOT NULL,
  UNIQUE KEY uq_achievements_name (name)
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE user_achievements (
  id             CHAR(24) PRIMARY KEY,
  user_id        CHAR(24) NOT NULL,
  achievement_id CHAR(24) NOT NULL,
  progress       INT NOT NULL DEFAULT 0,
  is_completed   BOOLEAN NOT NULL DEFAULT FALSE,
  earned_at      DATETIME(3) NOT NULL,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  UNIQUE KEY uq_user_achievements (user_id, achievement_id),
  CONSTRAINT fk_ua_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_ua_achievement FOREIGN KEY (achievement_id) REFERENCES achievements (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

-- ============================ 6. Tiện ích của người học ============================

CREATE TABLE learning_goals (
  id           CHAR(24) PRIMARY KEY,
  user_id      CHAR(24) NOT NULL,
  type         ENUM('lessons','vocabulary','kanji') NOT NULL,
  title        VARCHAR(300) NOT NULL,
  target       INT NOT NULL,
  deadline     CHAR(10) NULL,
  completed_at DATETIME(3) NULL,
  created_at   DATETIME(3) NOT NULL,
  updated_at   DATETIME(3) NOT NULL,
  KEY ix_goals_user (user_id, created_at),
  CONSTRAINT fk_goals_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE flashcard_decks (
  id             CHAR(24) PRIMARY KEY,
  user_id        CHAR(24) NOT NULL,
  parent_id      CHAR(24) NULL,
  title          VARCHAR(300) NOT NULL,
  description    TEXT NULL,
  is_public      BOOLEAN NOT NULL DEFAULT FALSE,
  tags           JSON NOT NULL,
  category       ENUM('vocabulary','kanji','grammar','custom','other') NOT NULL DEFAULT 'custom',
  level          ENUM('N5','N4','N3','N2','N1','beginner','intermediate','advanced','other') NULL,
  study_count    INT NOT NULL DEFAULT 0,
  favorite_count INT NOT NULL DEFAULT 0,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  KEY ix_decks_user (user_id, updated_at),
  CONSTRAINT fk_decks_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_decks_parent FOREIGN KEY (parent_id) REFERENCES flashcard_decks (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE flashcards (
  id            CHAR(24) PRIMARY KEY,
  deck_id       CHAR(24) NOT NULL,
  position      INT NOT NULL DEFAULT 0,
  front         TEXT NOT NULL,
  back          TEXT NOT NULL,
  front_subtext TEXT NULL,
  back_subtext  TEXT NULL,
  image_url     VARCHAR(500) NULL,
  audio_url     VARCHAR(500) NULL,
  created_at    DATETIME(3) NOT NULL,
  KEY ix_flashcards_deck (deck_id, position),
  CONSTRAINT fk_flashcards_deck FOREIGN KEY (deck_id) REFERENCES flashcard_decks (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE notebooks (
  id         CHAR(24) PRIMARY KEY,
  user_id    CHAR(24) NOT NULL,
  title      VARCHAR(300) NOT NULL,
  content    MEDIUMTEXT NOT NULL,
  type       ENUM('general','vocabulary','grammar','kanji','lesson') NOT NULL DEFAULT 'general',
  tags       JSON NOT NULL,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  KEY ix_notebooks_user (user_id, created_at),
  CONSTRAINT fk_notebooks_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE notifications (
  id           CHAR(24) PRIMARY KEY,
  recipient_id CHAR(24) NOT NULL,
  sender_id    CHAR(24) NULL,
  type         ENUM('SYSTEM','LESSON','EXAM','ACHIEVEMENT') NOT NULL DEFAULT 'SYSTEM',
  title        VARCHAR(300) NOT NULL,
  message      TEXT NOT NULL,
  data         JSON NOT NULL,
  is_read      BOOLEAN NOT NULL DEFAULT FALSE,
  read_at      DATETIME(3) NULL,
  created_at   DATETIME(3) NOT NULL,
  updated_at   DATETIME(3) NOT NULL,
  KEY ix_notifications_recipient (recipient_id, created_at),
  KEY ix_notifications_unread (recipient_id, is_read),
  CONSTRAINT fk_notifications_recipient FOREIGN KEY (recipient_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_notifications_sender FOREIGN KEY (sender_id) REFERENCES users (id) ON DELETE SET NULL
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE reports (
  id             CHAR(24) PRIMARY KEY,
  user_id        CHAR(24) NOT NULL,
  type           ENUM('bug','suggestion','content','other') NOT NULL,
  related_id     CHAR(24) NULL,
  related_type   VARCHAR(50) NULL,
  title          VARCHAR(200) NOT NULL,
  description    TEXT NOT NULL,
  priority       ENUM('low','medium','high','urgent') NOT NULL DEFAULT 'medium',
  status         ENUM('pending','in_progress','resolved','rejected') NOT NULL DEFAULT 'pending',
  admin_response TEXT NULL,
  resolved_at    DATETIME(3) NULL,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  KEY ix_reports_user (user_id, created_at),
  KEY ix_reports_status (status, priority, created_at),
  CONSTRAINT fk_reports_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE transactions (
  id             CHAR(24) PRIMARY KEY,
  user_id        CHAR(24) NOT NULL,
  type           ENUM('SUBSCRIPTION','DEPOSIT','SPEND','REWARD') NOT NULL,
  amount         DECIMAL(14,2) NOT NULL,
  currency       ENUM('VND','GOLD','GEM') NOT NULL DEFAULT 'VND',
  description    VARCHAR(500) NULL,
  status         ENUM('pending','processing','completed','failed','cancelled','refunded') NOT NULL DEFAULT 'pending',
  payment_method ENUM('BANK','MOMO','VNPAY','CARD','NONE') NOT NULL DEFAULT 'NONE',
  payment_ref_id VARCHAR(200) NULL,
  package_id     VARCHAR(100) NULL,
  notes          VARCHAR(1000) NULL,
  metadata       JSON NULL,
  created_at     DATETIME(3) NOT NULL,
  updated_at     DATETIME(3) NOT NULL,
  UNIQUE KEY uq_transactions_ref (payment_ref_id),
  KEY ix_transactions_user (user_id, created_at),
  KEY ix_transactions_status (status, created_at),
  CONSTRAINT fk_transactions_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;
