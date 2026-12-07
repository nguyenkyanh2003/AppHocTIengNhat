import express from 'express';

import { authenticateUser } from '../../middleware/auth.middleware.js';
import { asyncHandler } from '../../shared/http/async-handler.js';
import { validate } from '../../shared/http/validate.js';
import { createQuestController } from './quest.controller.js';
import * as schema from './quest.schema.js';
import { questService } from './quest.service.js';

/** Nhận dependency qua tham số để test dựng router với service và auth giả. */
export const createQuestRoutes = ({ service = questService, authenticate = authenticateUser } = {}) => {
  const controller = createQuestController(service);
  const router = express.Router();

  router.get('/today', authenticate, asyncHandler(controller.today));
  router.post('/today/claim', authenticate, validate({ body: schema.claimBody }), asyncHandler(controller.claim));

  return router;
};

export default createQuestRoutes();
