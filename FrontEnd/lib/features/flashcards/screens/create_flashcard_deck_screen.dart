import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';
import '../widgets/flashcard_form_parts.dart';

class CreateFlashcardDeckScreen extends StatefulWidget {
  const CreateFlashcardDeckScreen({super.key, this.parentId});

  /// Tạo làm bộ con của bộ này; `null` là bộ ngoài cùng.
  final String? parentId;

  /// Danh mục bộ thẻ và tên hiển thị.
  static const categories = {
    'vocabulary': 'Từ vựng',
    'kanji': 'Kanji',
    'grammar': 'Ngữ pháp',
    'custom': 'Tuỳ chỉnh',
    'other': 'Khác',
  };

  static const levels = ['N5', 'N4', 'N3', 'N2', 'N1', 'beginner', 'intermediate', 'advanced', 'other'];

  @override
  State<CreateFlashcardDeckScreen> createState() => _CreateFlashcardDeckScreenState();
}

class _CreateFlashcardDeckScreenState extends State<CreateFlashcardDeckScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedCategory = 'custom';
  String? _selectedLevel;
  bool _isPublic = false;
  FlashcardDeck? _parent;

  /// Bộ con thường cùng danh mục, cấp độ và chế độ công khai với bộ chứa nó.
  @override
  void initState() {
    super.initState();
    final parentId = widget.parentId;
    if (parentId == null) return;
    final parent = _parent = context.read<FlashcardProvider>().detailOf(parentId).valueOrNull;
    if (parent == null) return;
    _selectedCategory = parent.category;
    _selectedLevel = parent.level;
    _isPublic = parent.isPublic;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createDeck() async {
    if (!_formKey.currentState!.validate()) return;

    final result = await context.read<FlashcardProvider>().createDeck(FlashcardDeckDraft(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          isPublic: _isPublic,
          category: _selectedCategory,
          level: _selectedLevel,
          parentId: widget.parentId,
        ));
    if (!mounted) return;

    // Bộ mới còn trống: mở thẳng nó để thêm thẻ, khỏi phải tìm lại trong danh sách.
    if (result case ViewData(:final value)) {
      context.pushReplacement('/flashcards/${value.id}');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.errorOrNull!), backgroundColor: AppColors.errorStrong),
    );
  }

  bool get _isChild => widget.parentId != null;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.lg);
    return AppScaffold(
      title: _isChild ? 'Tạo bộ con' : 'Tạo bộ thẻ mới',
      body: ContentWidthLimit(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.page,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: flashcardInputDecoration(
                  label: 'Tiêu đề *',
                  hint: _isChild ? 'Ví dụ: Phần nghe, Từ vựng' : 'Ví dụ: Từ vựng N5 Chủ đề Gia đình',
                  icon: Icons.title,
                ),
                validator: requiredText('Vui lòng nhập tiêu đề'),
                maxLength: 100,
              ),
              gap,
              TextFormField(
                controller: _descriptionController,
                decoration: flashcardInputDecoration(
                  label: 'Mô tả (tuỳ chọn)',
                  hint: 'Mô tả ngắn về bộ thẻ này',
                  icon: Icons.description,
                ),
                maxLines: 3,
                maxLength: 300,
              ),
              gap,
              DropdownButtonFormField<String>(
                style: Theme.of(context).textTheme.bodyLarge,
                value: _selectedCategory,
                isExpanded: true,
                decoration: flashcardInputDecoration(label: 'Danh mục', icon: Icons.category),
                items: [
                  for (final MapEntry(key: value, value: name) in CreateFlashcardDeckScreen.categories.entries)
                    DropdownMenuItem(
                      value: value,
                      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _selectedCategory = value!),
              ),
              gap,
              DropdownButtonFormField<String>(
                style: Theme.of(context).textTheme.bodyLarge,
                value: _selectedLevel,
                isExpanded: true,
                decoration: flashcardInputDecoration(label: 'Trình độ (tuỳ chọn)', icon: Icons.bar_chart),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Không chọn', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  for (final level in CreateFlashcardDeckScreen.levels)
                    DropdownMenuItem(value: level, child: Text(level)),
                ],
                onChanged: (value) => setState(() => _selectedLevel = value),
              ),
              gap,
              CozyPanel(
                padding: EdgeInsets.zero,
                child: SwitchListTile(
                  title: const Text('Công khai'),
                  subtitle: const Text('Cho phép người khác xem và học bộ thẻ này'),
                  value: _isPublic,
                  onChanged: (value) => setState(() => _isPublic = value),
                  secondary: IconSquare(_isPublic ? Icons.public : Icons.lock_outline),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FlashcardInfoNote(switch (_parent) {
                final parent? => 'Bộ này sẽ nằm trong "${parent.title}". Tạo xong, nó mở ra ngay để bạn thêm thẻ.',
                null => 'Tạo xong, bộ thẻ mở ra ngay để bạn thêm thẻ.',
              }),
              const SizedBox(height: AppSpacing.xl),
              FlashcardSubmitButton(
                label: _isChild ? 'Tạo bộ con' : 'Tạo bộ thẻ',
                loading: context.watch<FlashcardProvider>().isSaving,
                onPressed: _createDeck,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
