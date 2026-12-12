import { list, ok } from '../../shared/http/respond.js';
import { convertDatesToVietnam } from '../../shared/utils/timezone.js';

/**
 * Controller thống kê học tập: chỉ map HTTP <-> service. [homeToday] là phần
 * "hôm nay học gì" của Trang chủ, tách service riêng vì nó ghép từ module khác.
 */
export const createProgressController = (service, homeToday) => ({
  async today(req, res) {
    const { level, word_level: wordLevel, day } = req.valid.query;
    return ok(res, await homeToday.today({ userId: req.user._id, level, wordLevel, day }));
  },

  async list(req, res) {
    const items = await service.listLessonProgress(req.user._id);
    return list(res, convertDatesToVietnam(items));
  },

  async stats(req, res) {
    return ok(res, await service.dashboardStats(req.user._id));
  },

  async timeline(req, res) {
    return list(res, await service.timeline(req.user._id, req.valid.query.period));
  },

  async heatmap(req, res) {
    return list(res, await service.heatmap(req.user._id, req.valid.query.year));
  },

  async breakdown(req, res) {
    return ok(res, await service.breakdown(req.user._id));
  },

  async adminAnalytics(req, res) {
    return ok(res, await service.adminAnalytics(req.valid.query.period));
  },
});

export default createProgressController;
