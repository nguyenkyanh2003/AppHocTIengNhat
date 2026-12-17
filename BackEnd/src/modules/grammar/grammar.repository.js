import Grammar from '../../../model/Grammar.js';
import Lesson from '../../../model/Lesson.js';

const LESSON_FIELDS = 'title level';
const RELATED_FIELDS = 'title structure level';

/**
 * Thứ tự giáo trình: cấp dễ trước (`'N5' > 'N1'` khi so chuỗi, nên giảm dần là
 * N5 → N1), rồi theo bài đầu tiên dạy mẫu đó — cấp và số thứ tự của bài trong
 * `lesson_id`. Mẫu chưa gắn bài nào xếp cuối cấp của nó (thiếu trường là nhỏ
 * nhất khi sắp giảm dần). `_id` giữ thứ tự cố định giữa các trang.
 */
export const COURSE_ORDER = Object.freeze({ level: -1, 'lesson.level': -1, 'lesson.order': 1, _id: 1 });

/** Mọi truy vấn Mongoose của ngữ pháp. */
export const createGrammarRepository = ({ Grammar: model, Lesson: lessonModel }) => ({
  findPage({ filter, sort, skip, limit }) {
    return model.find(filter).populate('lesson_id', LESSON_FIELDS).sort(sort).skip(skip).limit(limit).lean();
  },

  /**
   * Một trang theo [COURSE_ORDER]. Thứ tự nằm ở bài học nên phải nối sang
   * `lessons`; kết quả giữ đúng hình dạng của `findPage`, với `lesson_id` là
   * `{ _id, title, level }` hoặc `null`. `$match` đứng đầu để lọc xong mới nối.
   */
  findPageInCourseOrder({ filter, skip, limit }) {
    return model.aggregate([
      { $match: filter },
      {
        $lookup: {
          from: lessonModel.collection.name,
          let: { lessonId: '$lesson_id' },
          pipeline: [{ $match: { $expr: { $eq: ['$_id', '$$lessonId'] } } }, { $project: { title: 1, level: 1, order: 1 } }],
          as: 'lesson',
        },
      },
      { $set: { lesson: { $first: '$lesson' } } },
      { $sort: COURSE_ORDER },
      { $skip: skip },
      { $limit: limit },
      {
        $set: {
          lesson_id: {
            $cond: [{ $ifNull: ['$lesson._id', false] }, { _id: '$lesson._id', title: '$lesson.title', level: '$lesson.level' }, null],
          },
        },
      },
      { $unset: 'lesson' },
    ]);
  },

  count(filter) {
    return model.countDocuments(filter);
  },

  /**
   * Chi tiết một ngữ pháp đang hoạt động. Không đếm lượt xem: mỗi lần mở lại
   * đều cộng thì con số chẳng nói lên điều gì, và app không còn sắp theo nó.
   */
  findActive(id) {
    return model
      .findOne({ _id: id, is_active: true })
      .populate('lesson_id', LESSON_FIELDS)
      .populate('related_grammar', RELATED_FIELDS)
      .lean();
  },

  /** Bật lại bản đã xoá mềm có đúng khoá tự nhiên `(level, title)`, ghi nội dung mới. */
  reviveInactive({ level, title, set }, { session } = {}) {
    return model
      .findOneAndUpdate({ level, title, is_active: false }, { $set: { ...set, is_active: true } }, { returnDocument: 'after', runValidators: true, session })
      .lean();
  },

  /** Mảng một phần tử vì `session` chỉ có tác dụng khi `create` nhận mảng. */
  async create(doc, { session } = {}) {
    const [created] = await model.create([doc], { session });
    return created.toObject();
  },

  /** ID bài đang gắn, để biết chuyển bài từ đâu; `undefined` khi không có ngữ pháp này. */
  async findLessonId(id) {
    const grammar = await model.findById(id).select('lesson_id').lean();
    return grammar ? (grammar.lesson_id ?? null) : undefined;
  },

  updateById({ id, set }, { session } = {}) {
    return model.findByIdAndUpdate(id, { $set: set }, { returnDocument: 'after', runValidators: true, session }).lean();
  },

  deactivate(id) {
    return model.findByIdAndUpdate(id, { $set: { is_active: false } }, { returnDocument: 'after' }).lean();
  },
});

export const grammarRepository = createGrammarRepository({ Grammar, Lesson });
