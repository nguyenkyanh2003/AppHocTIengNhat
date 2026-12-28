import { database } from '../../shared/db/database.js';
import { listeningResults } from '../../shared/db/tables.js';

/**
 * Truy vấn MySQL của luyện nghe. Nội dung bài nghe là giáo trình cố định, đọc từ file
 * (`listening-content.js`); cơ sở dữ liệu chỉ giữ kết quả từng lượt.
 */
export const createListeningRepository = ({ db = database } = {}) => ({
  /** Điểm cao nhất, số lượt và lần đạt của người học theo từng bài nghe. */
  async progressByTrack(userId) {
    const rows = await db.on()(listeningResults.name).where({ user_id: userId })
      .select({ _id: 'track_id' })
      .max({ best_score: 'score', passed: 'passed' })
      .count({ attempts: '*' })
      .groupBy('track_id');
    return rows.map((row) => ({ ...row, passed: Boolean(row.passed) }));
  },

  async createResult(doc, { session } = {}) {
    const row = listeningResults.newRow(doc);
    await db.on(session)(listeningResults.name).insert(row);
    return listeningResults.fromRow(row);
  },
});

export const listeningRepository = createListeningRepository();

export default listeningRepository;
