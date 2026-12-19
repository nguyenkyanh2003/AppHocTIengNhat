import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';

/// Đầu Trang chủ: "Tối thứ Hai · Trình độ N5", lời chào lớn, và viên chuỗi ngày
/// có con dấu 続 bên phải.
///
/// Chuông thông báo chỉ hiện khi có thông báo chưa đọc — lúc không có gì mới,
/// đầu trang chỉ còn lời chào và chuỗi ngày như bản thiết kế.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.name,
    required this.now,
    required this.level,
    required this.streakDays,
    required this.unreadNotifications,
  });

  final String? name;
  final DateTime now;

  /// Trình độ đang học (N5…N1); `null` khi chưa biết.
  final String? level;

  /// Số ngày liên tiếp; `null` khi chưa tải được.
  final int? streakDays;

  final int unreadNotifications;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trimmed = name?.trim();
    final who = trimmed == null || trimmed.isEmpty ? 'bạn' : trimmed;
    return LayoutBuilder(builder: (context, constraints) {
      final scaledBody = MediaQuery.textScalerOf(context).scale(AppTypography.body);
      final compact = constraints.maxWidth < 540 * scaledBody / AppTypography.body;
      final kicker = [homeKicker(now), if (level != null) compact ? level! : 'Trình độ $level'].join(' · ');
      final greeting = compact ? 'Chào ${shortName(who)}!' : 'Chào $who!';
      final date = Text(kicker, style: AppTypography.ui(
        size: 13, weight: FontWeight.w600, color: colors.textSecondary,
      ));
      final title = Semantics(
        header: true,
        child: Text(
          greeting,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.heroDisplay(size: compact ? 26 : 30, color: colors.textPrimary),
        ),
      );
      final actions = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (unreadNotifications > 0) _Bell(),
          Flexible(child: _StreakChip(days: streakDays)),
        ],
      );
      if (compact) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxWidth < 260 * scaledBody / AppTypography.body)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [date, actions],
              )
            else
              Row(children: [Expanded(child: date), const SizedBox(width: AppSpacing.xs), actions]),
            const SizedBox(height: AppSpacing.xs),
            title,
          ],
        );
      }
      return Row(children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [date, const SizedBox(height: AppSpacing.xs), title],
        )),
        const SizedBox(width: AppSpacing.md),
        actions,
      ]);
    });
  }
}

/// Tên gọi trên màn hẹp: hai chữ cuối của họ tên ("Nguyễn Kỳ Anh" → "Kỳ Anh").
/// Chữ áp chót viết thường là danh xưng chứ không phải tên đệm ("Học viên
/// Demo" → "Demo", không phải "viên Demo").
String shortName(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return fullName.trim();
  final middle = parts[parts.length - 2];
  final isTitle = middle == middle.toLowerCase() && middle != middle.toUpperCase();
  return isTitle && parts.last != parts.last.toLowerCase() ? parts.last : '$middle ${parts.last}';
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.days});

  final int? days;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = switch (days) {
      null => '—',
      final days => '$days ngày',
    };
    return Semantics(
      button: true,
      label: 'Chuỗi ngày học: $label',
      excludeSemantics: true,
      onTap: () => context.push('/streak'),
      child: Material(
        color: colors.surface,
        shape: StadiumBorder(side: BorderSide(color: colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/streak'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HankoStamp('続', size: 32, dashed: (days ?? 0) == 0, fontSize: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(label, style: AppTypography.ui(
                      size: 15, weight: FontWeight.w800, color: colors.textPrimary,
                    )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bell extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          CozyIconButton(
            icon: CozyIcon.bell,
            tooltip: 'Thông báo (có thông báo chưa đọc)',
            onPressed: () => context.push('/notifications'),
          ),
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: context.colors.clay, shape: BoxShape.circle),
            ),
          ),
        ],
      );
}

/// "Tối thứ Hai" — buổi trong ngày kèm thứ, để lời chào biết người học đang ở
/// lúc nào. Sáng 5:00–10:59, trưa 11:00–12:59, chiều 13:00–17:59, còn lại tối.
String homeKicker(DateTime now) {
  final period = switch (now.hour) {
    >= 5 && < 11 => 'Sáng',
    >= 11 && < 13 => 'Trưa',
    >= 13 && < 18 => 'Chiều',
    _ => 'Tối',
  };
  const days = ['thứ Hai', 'thứ Ba', 'thứ Tư', 'thứ Năm', 'thứ Sáu', 'thứ Bảy', 'Chủ nhật'];
  return '$period ${days[now.weekday - 1]}';
}
