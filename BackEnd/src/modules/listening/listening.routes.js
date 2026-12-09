import express from 'express';

import { authenticateUser } from '../../middleware/auth.middleware.js';
import { asyncHandler } from '../../shared/http/async-handler.js';
import { validate } from '../../shared/http/validate.js';
import { createListeningController } from './listening.controller.js';
import * as schema from './listening.schema.js';
import { listeningService } from './listening.service.js';

/** Nhận dependency qua tham số để test dựng router với service và auth giả. */
export const createListeningRoutes = ({ service = listeningService, authenticate = authenticateUser } = {}) => {
  const controller = createListeningController({ service });
  const router = express.Router();

  router.get('/tracks', authenticate, validate({ query: schema.listQuery }), asyncHandler(controller.list));
  router.get('/tracks/:trackId', authenticate, validate({ params: schema.trackParams }), asyncHandler(controller.start));
  router.post(
    '/tracks/:trackId/submit',
    authenticate,
    validate({ params: schema.trackParams, body: schema.submitBody }),
    asyncHandler(controller.submit),
  );

  return router;
};

export default createListeningRoutes();
