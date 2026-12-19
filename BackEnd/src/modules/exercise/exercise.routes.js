import express from 'express';

import { authenticateAdmin, authenticateUser } from '../../middleware/auth.middleware.js';
import { asyncHandler } from '../../shared/http/async-handler.js';
import { validate } from '../../shared/http/validate.js';
import { exerciseAdminService } from './exercise-admin.service.js';
import { exerciseSubmissionService } from './exercise-submission.service.js';
import { createExerciseAdminController } from './exercise-admin.controller.js';
import { createExerciseController } from './exercise.controller.js';
import * as schema from './exercise.schema.js';
import { exerciseService } from './exercise.service.js';

/** Nhận dependency qua tham số để test dựng router với service và auth giả. */
export const createExerciseRoutes = ({
  service = exerciseService,
  submission = exerciseSubmissionService,
  admin = exerciseAdminService,
  authenticate = authenticateUser,
  authorizeAdmin = authenticateAdmin,
} = {}) => {
  const controller = createExerciseController({ service, submission });
  const manage = createExerciseAdminController(admin);
  const byId = validate({ params: schema.idParams });
  const router = express.Router();

  router.get('/level/:level', authenticate, validate({ params: schema.levelParams }), asyncHandler(controller.listByLevel));
  router.get('/lesson/:lessonID', authenticate, validate({ params: schema.lessonParams }), asyncHandler(controller.listByLesson));
  router.post(
    '/check/:id',
    authenticate,
    validate({ params: schema.idParams, body: schema.checkBody }),
    asyncHandler(controller.check),
  );
  router.post(
    '/submit/:id',
    authenticate,
    validate({ params: schema.idParams, body: schema.submitBody }),
    asyncHandler(controller.submit),
  );
  router.get('/history', authenticate, validate({ query: schema.historyQuery }), asyncHandler(controller.history));
  router.get('/result/:resultId', authenticate, validate({ params: schema.resultParams }), asyncHandler(controller.result));
  router.post(
    '/result/:resultId/review',
    authenticate,
    validate({ params: schema.resultParams }),
    asyncHandler(controller.addMissedToReview),
  );
  router.get('/admin/all', authorizeAdmin, validate({ query: schema.adminQuery }), asyncHandler(manage.list));
  router.get('/admin/:id', authorizeAdmin, byId, asyncHandler(manage.detail));
  router.post('/admin', authorizeAdmin, validate({ body: schema.createBody }), asyncHandler(manage.create));
  router.put('/admin/:id', authorizeAdmin, byId, validate({ body: schema.updateBody }), asyncHandler(manage.update));
  router.delete('/admin/:id', authorizeAdmin, byId, asyncHandler(manage.remove));
  // `/:id` đứng cuối: đặt trước thì nó nuốt mọi đường một đoạn ở trên.
  router.get('/:id', authenticate, validate({ params: schema.idParams }), asyncHandler(controller.detail));

  return router;
};

export default createExerciseRoutes();
