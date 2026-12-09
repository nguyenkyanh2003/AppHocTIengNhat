import { created, list, ok } from '../../shared/http/respond.js';

/** Luyện nghe: danh sách bài nghe, một lượt nghe, nộp bài. Người học lấy từ phiên. */
export const createListeningController = ({ service }) => ({
  async list(req, res) {
    return list(res, await service.listTracks({ userId: req.user._id, ...req.valid.query }));
  },

  async start(req, res) {
    return ok(res, await service.startSession({ trackId: req.valid.params.trackId }));
  },

  async submit(req, res) {
    const { attempt_id: attemptId, seed, answers } = req.valid.body;
    const { result, replayed } = await service.submit({
      userId: req.user._id,
      trackId: req.valid.params.trackId,
      attemptId,
      seed,
      answers,
    });
    // Gửi lại đúng lượt cũ không tạo thêm gì, nên không phải 201.
    return replayed ? ok(res, result) : created(res, result);
  },
});
