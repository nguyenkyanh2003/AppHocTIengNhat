import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/exercise.dart';
import '../providers/exercise_provider.dart';
import '../widgets/exercise_filters.dart';
import '../widgets/exercise_list_card.dart';

/// Danh sách bài tập: mọi bài, hoặc bài của một bài học khi có [lessonId].
class ExerciseListScreen extends StatefulWidget {
  const ExerciseListScreen({super.key, this.lessonId, this.lessonTitle});

  final String? lessonId;
  final String? lessonTitle;

  @override
  State<ExerciseListScreen> createState() => _ExerciseListScreenState();
}

class _ExerciseListScreenState extends State<ExerciseListScreen> {
  static const _all = 'Tất cả';

  /// Lọc ngay trên danh sách đã tải; cấp độ và loại bài lọc cùng lúc.
  String _level = _all;
  String _type = _all;

  /// Bản tải gần nhất, để hàng lọc không biến mất trong lúc tải lại.
  List<Exercise> _loaded = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context.read<ExerciseProvider>().loadExercises(lessonId: widget.lessonId);

  bool _matches(Exercise exercise) =>
      (_level == _all || exercise.level == _level) && (_type == _all || exercise.type == _type);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExerciseProvider>();
    _loaded = provider.exercises.valueOrNull ?? _loaded;
    final filtered = _level != _all || _type != _all;
    return AppScaffold(
      title: widget.lessonTitle == null ? 'Bài tập' : 'Bài tập: ${widget.lessonTitle}',
      onRefresh: _load,
      actions: [
        IconButton(
          icon: const Icon(Icons.history),
          tooltip: 'Lịch sử làm bài',
          onPressed: () => context.push('/exercise-history'),
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            ExerciseFilters(
              exercises: _loaded,
              selectedLevel: _level,
              selectedType: _type,
              selectLevel: (level) => setState(() => _level = level),
              selectType: (type) => setState(() => _type = type),
            ),
            Expanded(
              child: AsyncView<List<Exercise>>(
                state: provider.exercises.map((exercises) => exercises.where(_matches).toList()),
                onRetry: _load,
                isEmpty: (exercises) => exercises.isEmpty,
                emptyTitle: filtered ? 'Không tìm thấy bài tập phù hợp' : 'Chưa có bài tập nào',
                emptyIcon: Icons.quiz_outlined,
                emptyAction: filtered
                    ? TextButton(
                        onPressed: () => setState(() => _level = _type = _all),
                        child: const Text('Bỏ lọc, xem mọi bài tập'),
                      )
                    : null,
                builder: (context, exercises) => RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: AppSpacing.page,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: exercises.length,
                    itemBuilder: (context, index) => ExerciseListCard(exercise: exercises[index]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
