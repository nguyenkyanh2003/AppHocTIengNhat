import mongoose from 'mongoose';

/**
 * Một lượt luyện nghe đã nộp. Bài nghe là một hoạt động của giáo trình
 * いろどり, định danh `x05-1` (quyển, bài, hoạt động — xem `listening-content.js`),
 * nên không có collection bài nghe riêng: nội dung đọc từ file giáo trình.
 */
const ListeningResultSchema = new mongoose.Schema({
    user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    track_id: { type: String, required: true, trim: true },
    book: { type: String, enum: ['starter', 'elementary1', 'elementary2'], required: true },
    lesson: { type: Number, required: true, min: 1 },
    score: { type: Number, required: true, min: 0, max: 100 },
    correct_count: { type: Number, required: true, min: 0 },
    total_questions: { type: Number, required: true, min: 1 },
    passed: { type: Boolean, required: true },
    completed_at: { type: Date, default: Date.now },
}, { timestamps: true });

ListeningResultSchema.index({ user_id: 1, track_id: 1 });

export default mongoose.model('ListeningResult', ListeningResultSchema);
