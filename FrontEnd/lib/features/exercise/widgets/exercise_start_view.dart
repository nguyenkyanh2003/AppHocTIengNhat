import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/level_badge.dart';
import '../models/exercise.dart';

/// Màn giới thiệu trước khi bắt đầu làm bài, kèm lựa chọn Luyện hay Thi.
///
/// Luyện là mặc định: phần lớn lượt làm bài là để học, và biết sai ngay ở câu
/// vừa làm thì nhớ lâu hơn biết sai ở trang kết quả. Thi dành cho lúc muốn đo
/// sức mình đúng như phòng thi — có giờ, chấm khi nộp.
class ExerciseStartView extends StatelessWidget {
  const ExerciseStartView({
    super.key,
    required this.exercise,
    required this.mode,
    required this.onModeChanged,
    required this.startExercise,
  });

  final Exercise exercise;
  final ExerciseMode mode;
  final ValueChanged<ExerciseMode> onModeChanged;
  final VoidCallback startExercise;

  /// Mở thẳng đường dẫn bài tập thì không có gì để pop: lùi về danh sách.
  void _close(BuildContext context) => context.canPop() ? context.pop() : context.go('/exercise');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final description = exercise.description;
    final practice = mode == ExerciseMode.practice;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        tooltip: 'Đóng',
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => _close(context),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadius.xlAll),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                LevelBadge(exercise.level),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                                  decoration: BoxDecoration(color: colors.primarySoft, borderRadius: AppRadius.mdAll),
                                  child: Text(exercise.type,
                                      style: textTheme.labelLarge
                                          ?.copyWith(color: colors.primaryStrong, fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ),
                            AppGap.lg,
                            Text(exercise.title,
                                style: textTheme.headlineSmall
                                    ?.copyWith(color: colors.textPrimary, fontWeight: FontWeight.w700)),
                            if (description != null) ...[
                              AppGap.md,
                              Text(description, style: textTheme.bodyLarge?.copyWith(color: colors.textSecondary)),
                            ],
                            AppGap.xl,
                            _InfoRow(
                              icon: Icons.quiz,
                              label: 'Số câu hỏi',
                              value: '${exercise.questions.length} câu',
                              tone: AppColors.primary,
                            ),
                            AppGap.md,
                            _InfoRow(
                              icon: Icons.timer,
                              label: 'Thời gian',
                              value: practice || exercise.timeLimit <= 0 ? 'Không tính giờ' : '${exercise.timeLimit} phút',
                              tone: AppColors.warning,
                            ),
                            AppGap.md,
                            _InfoRow(
                              icon: Icons.check_circle,
                              label: 'Điểm đạt',
                              value: '${exercise.passScore}%',
                              tone: AppColors.success,
                            ),
                            AppGap.xl,
                            _ModePicker(mode: mode, onChanged: onModeChanged),
                            AppGap.xl,
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: startExercise,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(54),
                                  shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
                                  textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                child: const Text('Bắt đầu làm bài'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Luyện hay Thi, kèm một câu nói rõ hai chế độ khác nhau ở đâu.
class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.mode, required this.onChanged});

  final ExerciseMode mode;
  final ValueChanged<ExerciseMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ModeTile(
                label: 'Luyện',
                selected: mode == ExerciseMode.practice,
                onTap: () => onChanged(ExerciseMode.practice),
              ),
            ),
            AppGap.sm,
            Expanded(
              child: _ModeTile(
                label: 'Thi',
                selected: mode == ExerciseMode.exam,
                onTap: () => onChanged(ExerciseMode.exam),
              ),
            ),
          ],
        ),
        AppGap.sm,
        Text(
          mode == ExerciseMode.practice
              ? 'Biết đúng sai và xem lời giải ngay sau mỗi câu. Không tính giờ.'
              : 'Tính giờ như phòng thi, chấm điểm khi nộp bài.',
          style: textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
        ),
      ],
    );
  }
}

/// Một nửa của công tắc Luyện/Thi.
///
/// Không dùng `SegmentedButton`: ở bề rộng 320 với cỡ chữ ×2 nó làm màn này
/// tràn (`exercise_session_test`). Ô này cao theo chữ.
class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primarySoft : colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.buttonAll,
          side: BorderSide(color: selected ? colors.primary : colors.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: selected ? colors.primaryStrong : colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, required this.tone});

  final IconData icon;
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(color: tone.withValues(alpha: 0.1), borderRadius: AppRadius.smAll),
          child: Icon(icon, color: colors.readable(tone), size: 20),
        ),
        AppGap.md,
        Expanded(child: Text(label, style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary))),
        AppGap.sm,
        Flexible(
          child: Text(value,
              textAlign: TextAlign.end,
              style: textTheme.bodyLarge?.copyWith(color: colors.textPrimary, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
