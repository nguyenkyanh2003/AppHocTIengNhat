import mongoose from 'mongoose';

import ListeningResult from '../../../model/ListeningResult.js';

/**
 * Truy vấn Mongoose của luyện nghe. Nội dung bài nghe là giáo trình cố định,
 * đọc từ file (`listening-content.js`); DB chỉ giữ kết quả từng lượt.
 */
export const createListeningRepository = ({ ListeningResult: resultModel = ListeningResult } = {}) => ({
  /** Điểm cao nhất, số lượt và lần đạt của người học theo từng bài nghe. */
  progressByTrack(userId) {
    return resultModel.aggregate([
      { $match: { user_id: new mongoose.Types.ObjectId(String(userId)) } },
      {
        $group: {
          _id: '$track_id',
          best_score: { $max: '$score' },
          attempts: { $sum: 1 },
          passed: { $max: '$passed' },
        },
      },
    ]);
  },

  /** `create` với mảng một phần tử để `session` có tác dụng (xem exercise). */
  async createResult(doc, { session } = {}) {
    const [created] = await resultModel.create([doc], { session });
    return created.toObject();
  },
});

export const listeningRepository = createListeningRepository();

export default listeningRepository;
