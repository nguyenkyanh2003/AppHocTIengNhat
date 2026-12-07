import { list, ok } from '../../shared/http/respond.js';

/** Controller chỉ map HTTP <-> service. */
export const createHanvietController = (service) => ({
  async family(req, res) {
    return ok(res, await service.family(req.valid.params.id));
  },

  async quiz(req, res) {
    return list(res, await service.quiz(req.valid.query));
  },
});
