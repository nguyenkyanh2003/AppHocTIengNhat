import { created, ok, paginated } from '../../shared/http/respond.js';

/** Quản trị bài tập; route đã chặn người không phải quản trị viên. */
export const createExerciseAdminController = (service) => ({
  async list(req, res) {
    return paginated(res, await service.list(req.valid.query));
  },

  async detail(req, res) {
    return ok(res, await service.detail(req.valid.params.id));
  },

  async create(req, res) {
    return created(res, await service.create(req.valid.body), { message: 'Đã thêm bài tập.' });
  },

  async update(req, res) {
    return ok(res, await service.update(req.valid.params.id, req.valid.body), { message: 'Đã cập nhật bài tập.' });
  },

  async remove(req, res) {
    await service.remove(req.valid.params.id);
    return ok(res, { deleted: true }, { message: 'Đã xoá bài tập.' });
  },
});
