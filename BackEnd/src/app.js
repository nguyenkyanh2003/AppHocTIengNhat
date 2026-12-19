import express from 'express';
import cors from 'cors';

import UserRoutes from './modules/users/user.routes.js';
import VocabularyRoutes from './modules/vocabulary/vocabulary.routes.js';
import KanjiRoutes from './modules/kanji/kanji.routes.js';
import LessonRoutes from './modules/lessons/lesson.routes.js';
import ExerciseRoutes from './modules/exercise/exercise.routes.js';
import ProgressRoutes from './modules/progress/progress.routes.js';
import JLPTRoutes from './modules/jlpt/jlpt.routes.js';
import GrammarRoutes from './modules/grammar/grammar.routes.js';
import NotificationRoutes from './modules/notifications/notification.routes.js';
import TransactionRoutes from './modules/transactions/transaction.routes.js';
import NewsRoutes from './modules/news/news.routes.js';
import NoteBookRoutes from './modules/notebook/notebook.routes.js';
import ReportRoutes from './modules/reports/report.routes.js';
import SrsRoutes from './modules/srs/srs.routes.js';
import LessonProgressRoutes from './modules/lesson-progress/lesson-progress.routes.js';
import StreakRoutes from './modules/streaks/streak.routes.js';
import AchievementRoutes from './modules/achievements/achievement.routes.js';
import SettingsRoutes from './modules/settings/settings.routes.js';
import FlashcardRoutes from './modules/flashcards/flashcard.routes.js';
import SearchRoutes from './modules/search/search.routes.js';
import GoalRoutes from './modules/goals/goal.routes.js';
import QuestRoutes from './modules/quests/quest.routes.js';
import HanvietRoutes from './modules/hanviet/hanviet.routes.js';
import ListeningRoutes from './modules/listening/listening.routes.js';
import timezoneMiddleware from './middleware/timezone.middleware.js';
import { errorHandler, notFoundHandler } from './middleware/error.middleware.js';
import { productionResponseSanitizer, securityHeaders } from './middleware/security.middleware.js';
import env from './config/env.js';
import { UPLOADS_ROOT } from './shared/files/image-store.js';
import { createMediaMirror } from './shared/files/media-mirror.js';
import { LISTENING_AUDIO_PREFIX, LISTENING_AUDIO_ROOT } from './modules/listening/listening-content.js';

const app = express();

app.disable('x-powered-by');
// Sau reverse proxy, `req.ip` (giới hạn đăng nhập theo IP) chỉ đúng khi khai số proxy.
app.set('trust proxy', env.trustProxy);
app.use(securityHeaders);
app.use(productionResponseSanitizer(env.nodeEnv));
app.use(cors({
  origin(origin, callback) {
    if (!origin || env.nodeEnv !== 'production' || env.corsOrigins.includes(origin)) {
      return callback(null, true);
    }
    return callback(Object.assign(new Error('Origin không được CORS cho phép.'), { status: 403 }));
  },
}));
app.use(express.json({ limit: '1mb' }));
app.use(timezoneMiddleware);
app.use('/uploads', express.static(UPLOADS_ROOT));
// Âm thanh いろどり của luyện nghe: hàng trăm MB, nằm ở data/audio và không vào git.
app.use(LISTENING_AUDIO_PREFIX, express.static(LISTENING_AUDIO_ROOT));
// Máy chủ không có ổ đĩa lâu dài: tệp không có tại chỗ thì lấy từ kho media.
if (env.mediaRepo && env.mediaToken) {
  const mirror = createMediaMirror({ repo: env.mediaRepo, token: env.mediaToken });
  app.use('/uploads', mirror('uploads'));
  app.use(LISTENING_AUDIO_PREFIX, mirror('audio'));
  app.use('/download', mirror('download'));
}
if (env.webRoot) {
  // Flutter không đổi tên main.dart.js theo nội dung, nên trình duyệt phải hỏi lại mỗi lần.
  app.use(express.static(env.webRoot, { setHeaders: (res) => res.setHeader('Cache-Control', 'no-cache') }));
}

app.use('/api/users', UserRoutes);
app.use('/api/vocabulary', VocabularyRoutes);
app.use('/api/kanji', KanjiRoutes);
app.use('/api/lesson', LessonRoutes);
app.use('/api/exercise', ExerciseRoutes);
app.use('/api/progress', ProgressRoutes);
app.use('/api/jlpt', JLPTRoutes);
app.use('/api/grammar', GrammarRoutes);
app.use('/api/notifications', NotificationRoutes);
app.use('/api/transactions', TransactionRoutes);
app.use('/api/news', NewsRoutes);
app.use('/api/notebook', NoteBookRoutes);
app.use('/api/report', ReportRoutes);
app.use('/api/srs', SrsRoutes);
app.use('/api/lesson-progress', LessonProgressRoutes);
app.use('/api/streak', StreakRoutes);
app.use('/api/achievement', AchievementRoutes);
app.use('/api/settings', SettingsRoutes);
app.use('/api/flashcard', FlashcardRoutes);
app.use('/api/search', SearchRoutes);
app.use('/api/goal', GoalRoutes);
app.use('/api/quest', QuestRoutes);
app.use('/api/hanviet', HanvietRoutes);
app.use('/api/listening', ListeningRoutes);

app.get('/', (req, res) => {
  res.json({
    message: 'API Mixi · Ứng dụng hỗ trợ học tiếng Nhật',
    version: '1.0.0',
    endpoints: [
      '/api/users',
      '/api/vocabulary',
      '/api/kanji',
      '/api/lesson',
      '/api/exercise',
      '/api/progress',
      '/api/jlpt',
      '/api/grammar',
      '/api/notifications',
      '/api/news',
      '/api/notebook',
      '/api/report',
      '/api/srs',
      '/api/lesson-progress',
      '/api/streak',
      '/api/achievement',
      '/api/settings',
      '/api/flashcard',
      '/api/search',
      '/api/goal',
      '/api/listening',
    ],
  });
});

app.use(notFoundHandler);
app.use(errorHandler);

export default app;
