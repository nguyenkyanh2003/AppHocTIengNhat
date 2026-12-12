import mongoose from 'mongoose';

import ActivityEvent from '../../../model/ActivityEvent.js';
import AuthSession from '../../../model/AuthSession.js';
import ExerciseResult from '../../../model/ExerciseResult.js';
import FlashcardDeck from '../../../model/FlashcardDeck.js';
import LearningGoal from '../../../model/LearningGoal.js';
import LearningHistory from '../../../model/LearningHistory.js';
import LessonProgress from '../../../model/LessonProgress.js';
import ListeningResult from '../../../model/ListeningResult.js';
import Notebook from '../../../model/NoteBook.js';
import Notification from '../../../model/Notification.js';
import Report from '../../../model/Report.js';
import SRSProgress from '../../../model/SRSProgress.js';
import StreakDay from '../../../model/StreakDay.js';
import StreakSettings from '../../../model/StreakSettings.js';
import Transaction from '../../../model/Transaction.js';
import User from '../../../model/User.js';
import UserAchievement from '../../../model/UserAchievement.js';
import UserStreak from '../../../model/UserStreak.js';

/**
 * Mọi collection giữ dữ liệu của riêng một người, kèm trường trỏ tới người đó.
 *
 * Xoá tài khoản là xoá hết các collection này: chính sách riêng tư hứa như vậy.
 * `tests/account-data.repository.test.js` dò mọi model có `ref: 'User'`, nên
 * thêm model mới mà quên ghi vào đây thì test đỏ.
 */
export const PERSONAL_DATA = Object.freeze([
  [ActivityEvent, 'user'],
  [AuthSession, 'user'],
  [ExerciseResult, 'user_id'],
  [FlashcardDeck, 'user'],
  [LearningGoal, 'user'],
  [LearningHistory, 'user'],
  [LessonProgress, 'user'],
  [ListeningResult, 'user_id'],
  [Notebook, 'user_id'],
  [Notification, 'recipient'],
  [Report, 'user_id'],
  [SRSProgress, 'user'],
  [StreakDay, 'user'],
  [StreakSettings, 'user'],
  [Transaction, 'user'],
  [UserAchievement, 'user'],
  [UserStreak, 'user'],
]);

/**
 * Trường trỏ tới người dùng nhưng không phải dữ liệu của người đó, nên không bị
 * xoá theo: thông báo một quản trị viên đã gửi cho người khác (chỉ bỏ tên người
 * gửi) và đề thi do quản trị viên soạn (giữ nguyên).
 */
export const KEPT_REFERENCES = Object.freeze(['Notification.sender', 'JLPT.creator_id']);

/**
 * Nhóm học đã gỡ khỏi app (2026-12-09) nhưng dữ liệu cũ còn trong database, không
 * còn model: tin nhắn của người đó và tư cách thành viên vẫn là dữ liệu cá nhân.
 */
const eraseLegacyGroups = async ({ connection, userId, session }) => {
  const id = new mongoose.Types.ObjectId(String(userId));
  await connection.collection('groupchats').deleteMany({ user_id: id }, { session });
  await connection.collection('studygroups').updateMany(
    { 'members.user_id': id },
    { $pull: { members: { user_id: id } } },
    { session },
  );
};

/**
 * Xoá một tài khoản cùng toàn bộ dữ liệu học của nó. Chạy tuần tự trong
 * transaction của caller: một session không nhận nhiều lệnh song song.
 */
export const createAccountDataRepository = ({
  User: userModel = User,
  personalData = PERSONAL_DATA,
  Notification: notificationModel = Notification,
  connection = mongoose.connection,
} = {}) => ({
  /** Trả hồ sơ vừa xoá (không kèm mật khẩu) để dọn ảnh đại diện; không có tài khoản thì `null`. */
  async eraseAccount({ userId, session }) {
    const user = await userModel.findByIdAndDelete(userId, { session }).select('-MatKhau').lean();
    if (!user) return null;
    for (const [model, field] of personalData) {
      await model.deleteMany({ [field]: userId }, { session });
    }
    await notificationModel.updateMany({ sender: userId }, { $set: { sender: null } }, { session });
    await eraseLegacyGroups({ connection, userId, session });
    return user;
  },
});

export const accountDataRepository = createAccountDataRepository();
