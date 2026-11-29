import mongoose from 'mongoose';

const ExampleSchema = new mongoose.Schema({
    word: { type: String, required: true },
    hiragana: { type: String, required: true },
    meaning: { type: String, required: true }
}, { _id: false }); // tránh tạo _id thừa cho mỗi ví dụ

const KanjiSchema = new mongoose.Schema({
    lessonId: { type: mongoose.Schema.Types.ObjectId, ref: 'Lesson', index: true },
    character: { type: String, required: true, unique: true, trim: true },
    hanviet: { type: String, trim: true },
    onyomi: { type: [String], default: [] },
    kunyomi: { type: [String], default: [] },
    meaning: { type: String, trim: true },
    
    level: { 
        type: String, 
        enum: ['N5', 'N4', 'N3', 'N2', 'N1'], 
        index: true 
    },

    stroke_order_svg: String,
    strokeOrderImage: String,

    // Từ KANJIDIC2 (xem scripts/import-kanji-catalog.js). `radical` là số bộ thủ
    // Khang Hy 1–214 — khoá nhóm "học theo bộ thủ"; `frequency` là thứ hạng
    // xuất hiện trên báo (1 = hay gặp nhất), không có với chữ hiếm.
    radical: { type: Number, min: 1, max: 214 },
    stroke_count: { type: Number, min: 1 },
    frequency: { type: Number, min: 1 },
    meaning_en: { type: String, trim: true },
    
    examples: {
        type: [ExampleSchema],
        default: []
    }

}, { timestamps: true });

// Nhóm theo bộ thủ trong từng cấp: đếm số chữ mỗi bộ và lọc danh sách theo bộ.
KanjiSchema.index({ radical: 1, level: 1 });

// Text index để tìm kiếm nhanh theo character và meaning
KanjiSchema.index({ character: 'text', meaning: 'text' });

export default mongoose.model('Kanji', KanjiSchema);
