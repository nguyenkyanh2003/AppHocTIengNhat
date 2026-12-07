import express from 'express';

import { authenticateUser } from '../../middleware/auth.middleware.js';
import { asyncHandler } from '../../shared/http/async-handler.js';
import { validate } from '../../shared/http/validate.js';
import { createHanvietController } from './hanviet.controller.js';
import * as schema from './hanviet.schema.js';
import { hanvietService } from './hanviet.service.js';

/** Nhận dependency qua tham số để test dựng router với service và auth giả. */
export const createHanvietRoutes = ({ service = hanvietService, authenticate = authenticateUser } = {}) => {
  const controller = createHanvietController(service);
  const router = express.Router();

  router.get('/kanji/:id', authenticate, validate({ params: schema.kanjiParams }), asyncHandler(controller.family));
  router.get('/quiz', authenticate, validate({ query: schema.quizQuery }), asyncHandler(controller.quiz));

  return router;
};

export default createHanvietRoutes();
