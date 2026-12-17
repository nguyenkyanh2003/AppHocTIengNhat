import Exercise from '../../../model/Exercise.js';
import ExerciseResult from '../../../model/ExerciseResult.js';
import Lesson from '../../../model/Lesson.js';

const LESSON_FIELDS = 'title level';
const NEWEST_FIRST = { createdAt: -1, _id: -1 };

/** Truy vấn Mongoose của phần quản trị bài tập: thấy cả bài đang ẩn và đáp án đúng. */
export const createExerciseAdminRepository = ({
  Exercise: exerciseModel = Exercise,
  ExerciseResult: resultModel = ExerciseResult,
  Lesson: lessonModel = Lesson,
} = {}) => ({
  /** `questions` lấy về chỉ để đếm; service bỏ nó trước khi trả ra ngoài. */
  findPage({ filter, skip, limit }) {
    return exerciseModel
      .find(filter)
      .populate('lesson_id', LESSON_FIELDS)
      .sort(NEWEST_FIRST)
      .skip(skip)
      .limit(limit)
      .lean();
  },

  count(filter) {
    return exerciseModel.countDocuments(filter);
  },

  findById(id) {
    return exerciseModel.findById(id).populate('lesson_id', LESSON_FIELDS).lean();
  },

  lessonExists(id) {
    return lessonModel.exists({ _id: id });
  },

  hasResults(id) {
    return resultModel.exists({ exercise_id: id });
  },

  async create(doc) {
    return (await exerciseModel.create(doc)).toObject();
  },

  updateById({ id, set }) {
    return exerciseModel
      .findByIdAndUpdate(id, { $set: set }, { returnDocument: 'after', runValidators: true })
      .populate('lesson_id', LESSON_FIELDS)
      .lean();
  },

  deleteById(id) {
    return exerciseModel.findByIdAndDelete(id).lean();
  },
});

export const exerciseAdminRepository = createExerciseAdminRepository();
