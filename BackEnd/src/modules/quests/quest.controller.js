import { ok } from '../../shared/http/respond.js';

/** Controller chỉ map HTTP <-> service; người học luôn lấy từ phiên đăng nhập. */
export const createQuestController = (service) => ({
  async today(req, res) {
    return ok(res, await service.today({ userId: req.user._id }));
  },

  async claim(req, res) {
    return ok(res, await service.claim({ userId: req.user._id }));
  },
});
