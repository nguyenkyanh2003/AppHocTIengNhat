import Vocabulary from '../../../model/Vocabulary.js';
import Lesson from '../../../model/Lesson.js';
import Kanji from '../../../model/Kanji.js';

const LESSON_FIELDS = 'title level';

/**
 * Mọi truy vấn Mongoose của domain từ vựng.
 *
 * Service chỉ gọi repository, không import model. Nhờ vậy test service chỉ cần
 * truyền một repository giả, không cần MongoDB.
 */
export const createVocabularyRepository = ({
  Vocabulary: vocabularyModel,
  Lesson: lessonModel,
  Kanji: kanjiModel,
}) => ({
  findPage({ filter, sort, skip, limit }) {
    return vocabularyModel
      .find(filter)
      .populate('lesson', LESSON_FIELDS)
      .sort(sort)
      .skip(skip)
      .limit(limit)
      .lean();
  },

  count(filter) {
    return vocabularyModel.countDocuments(filter);
  },

  findAll({ filter, sort }) {
    return vocabularyModel
      .find(filter)
      .populate('lesson', LESSON_FIELDS)
      .sort(sort)
      .lean();
  },

  findDetailById(id) {
    return vocabularyModel
      .findById(id)
      .populate('lesson', LESSON_FIELDS)
      .populate('related_kanjis')
      .lean();
  },

  findById(id) {
    return vocabularyModel.findById(id).lean();
  },

  findKanjiByCharacters(characters) {
    if (characters.length === 0) return [];
    return kanjiModel
      .find({ character: { $in: characters } })
      .select('character hanviet meaning')
      .lean();
  },

  /**
   * Từ liên quan để gợi ý học tiếp: từ chứa chung chữ Hán nếu có, không thì
   * cùng chủ đề và cùng cấp. Cùng cấp xếp trước để không gợi ý từ N1 cho
   * người đang học N5.
   */
  async findRelated({ vocabulary, characters, limit }) {
    const fields = 'word hiragana meaning level';
    const filter = characters.length > 0
      ? { word: { $regex: `[${characters.join('')}]` } }
      : vocabulary.topic
        ? { topic: vocabulary.topic, level: vocabulary.level }
        : null;
    if (!filter) return [];

    filter._id = { $ne: vocabulary._id };
    // Tên riêng trong giáo trình (桜大学, ...) không đáng gợi ý để học.
    if (!filter.topic) filter.topic = { $ne: 'proper' };
    const [sameLevel, others] = await Promise.all([
      vocabularyModel.find({ ...filter, level: vocabulary.level }).select(fields).limit(limit).lean(),
      vocabularyModel.find({ ...filter, level: { $ne: vocabulary.level } }).select(fields).limit(limit).lean(),
    ]);
    return [...sameLevel, ...others].slice(0, limit);
  },

  /** Chỉ các trường dùng để chia bộ, theo thứ tự nhập từ giáo trình. */
  findSetFields(level) {
    return vocabularyModel
      .find({ level })
      .select('_id topic word_type difficulty')
      .sort({ _id: 1 })
      .lean();
  },

  /** Trả về theo đúng thứ tự `ids` — thứ tự học trong bộ. */
  async findByIdsInOrder(ids) {
    const docs = await vocabularyModel.find({ _id: { $in: ids } }).lean();
    const byId = new Map(docs.map((doc) => [String(doc._id), doc]));
    return ids.map((id) => byId.get(String(id))).filter(Boolean);
  },

  findPopulatedById(id) {
    return vocabularyModel
      .findById(id)
      .populate('lesson', LESSON_FIELDS)
      .lean();
  },

  /** Mảng một phần tử vì `session` chỉ có tác dụng khi `create` nhận mảng. */
  async create(payload, { session } = {}) {
    const [created] = await vocabularyModel.create([payload], { session });
    return created;
  },

  updateById(id, data, { session } = {}) {
    return vocabularyModel
      .findByIdAndUpdate(id, data, { returnDocument: 'after', runValidators: true, session })
      .populate('lesson', LESSON_FIELDS)
      .lean();
  },

  deleteById(id, { session } = {}) {
    return vocabularyModel.findByIdAndDelete(id, { session }).lean();
  },

  insertMany(rows, { session } = {}) {
    return vocabularyModel.insertMany(rows, { session });
  },

  /** Các cặp (word, hiragana) trong [pairs] đã có trong kho. */
  findExistingWords(pairs) {
    if (pairs.length === 0) return Promise.resolve([]);
    return vocabularyModel.find({ $or: pairs }).select('word hiragana -_id').lean();
  },

  lessonExists(lessonId) {
    return lessonModel.exists({ _id: lessonId });
  },
});

export const vocabularyRepository = createVocabularyRepository({
  Vocabulary,
  Lesson,
  Kanji,
});

export default vocabularyRepository;
