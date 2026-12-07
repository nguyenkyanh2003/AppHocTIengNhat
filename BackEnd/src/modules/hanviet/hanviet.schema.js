import { z } from 'zod';

import { jlptLevel, objectId, optionalQuery } from '../../shared/http/schemas.js';

export const QUIZ_MIN = 5;
export const QUIZ_MAX = 20;
export const QUIZ_DEFAULT = 10;

export const kanjiParams = z.object({ id: objectId });

export const quizQuery = z.object({
  level: optionalQuery(jlptLevel).transform((value) => value ?? 'N5'),
  count: optionalQuery(z.coerce.number().int().min(QUIZ_MIN).max(QUIZ_MAX)).transform((value) => value ?? QUIZ_DEFAULT),
});
