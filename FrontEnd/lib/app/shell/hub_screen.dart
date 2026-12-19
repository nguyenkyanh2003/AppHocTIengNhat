import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/home/models/next_lesson.dart';
import '../../features/home/providers/home_provider.dart';
import '../../features/lessons/models/lesson_emblem.dart';
import '../../shared/widgets/content_pane.dart';
import '../../shared/widgets/cozy_controls.dart';
import '../../shared/widgets/cozy_marks.dart';
import '../../shared/widgets/hub_tile.dart';
import '../../shared/widgets/line_icon.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_navigation.dart';

/// Trang hub của một đích đến (bản thiết kế Japanese Cozy): tiêu đề lớn, một
/// thẻ sage đề cử, nhóm đầu là lưới hai cột, các nhóm sau là danh sách.
///
/// Một màn hình duy nhất phục vụ mọi nhóm (`/study`, `/review`, `/account`,
/// `/admin`) vì chúng chỉ khác nhau ở dữ liệu, không khác nhau ở bố cục. Mỗi hub
/// có nhiều nhất một mục đề cử và các nhóm có tiêu đề, nhiều nhất bốn mục.
///
/// Số cột của lưới tính từ **bề rộng vùng nội dung** (`LayoutBuilder`), không từ
/// bề rộng cửa sổ — ở đây rail đã chiếm chỗ rồi.
class HubScreen extends StatelessWidget {
  const HubScreen({super.key, required this.destinationPath});

  final String destinationPath;

  @override
  Widget build(BuildContext context) {
    final destination = AppNavigation.destinations(context).firstWhere((d) => d.path == destinationPath);
    final colors = context.colors;
    final footer = destination.footer;
    final featured = destination.featured;
    final groups = destination.groups.entries.toList();

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContentPane(
            maxWidth: AppContentWidth.reading,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(destination.label,
                            style: AppTypography.ui(size: 28, weight: FontWeight.w800, color: colors.textPrimary)),
                      ),
                    ),
                    if (destinationPath == '/study')
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: CozyIconButton(
                          icon: CozyIcon.search,
                          tooltip: 'Tìm kiếm',
                          strokeWidth: 1.8,
                          iconSize: 22,
                          onPressed: () => context.push('/search'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (featured != null) ...[
                  _FeatureTile(entry: featured),
                  const SizedBox(height: AppSpacing.sm),
                ],
                for (final (index, group) in groups.indexed) ...[
                  if (group.key case final title?) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: SectionLabel(title, size: 13),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (index == 0) _EntryGrid(entries: group.value) else _EntryList(entries: group.value),
                ],
                if (footer != null) ...[
                  const SizedBox(height: AppSpacing.xxl),
                  footer(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon nét mảnh của bản thiết kế cho các mục quen thuộc.
final Map<String, LineIconData> _lineIcons = {
  '/lessons': CozyIcon.book,
  '/roadmap': CozyIcon.book,
  '/vocabulary': CozyIcon.bookmark,
  '/kanji': CozyIcon.brush,
  '/grammar': CozyIcon.grammar,
  '/kana': CozyIcon.grid,
  '/exercise': CozyIcon.pencil,
  '/hanviet': CozyIcon.bridge,
  '/jlpt': CozyIcon.target,
  '/listening': CozyIcon.headphones,
  '/news': CozyIcon.news,
  '/search': CozyIcon.search,
  '/srs': CozyIcon.cards,
  '/flashcards': CozyIcon.cards,
  '/notebook': CozyIcon.pencil,
  '/profile': CozyIcon.person,
  '/notifications': CozyIcon.bell,
  '/streak': CozyIcon.flag,
  '/achievements': CozyIcon.ring,
};

/// Thẻ đề cử. Ở hub Học, thẻ nói luôn bài nên học tiếp và tiến độ trình độ
/// (cùng nguồn với Trang chủ, nên hai chỗ không bao giờ lệch).
class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.entry});

  final AppNavEntry entry;

  @override
  Widget build(BuildContext context) {
    final next = entry.path == '/roadmap' ? _nextLesson(context) : null;
    final lesson = next?.lesson;
    return HubFeatureTile(
      label: lesson != null ? 'Tiếp theo: Bài ${lesson.order}\n${lesson.displayTitle}' : entry.label,
      subtitle: entry.subtitle,
      icon: entry.icon,
      kicker: next == null ? null : 'Lộ trình ${next.level} · ${next.completedInLevel}/${next.totalInLevel} bài',
      progress: next == null || next.totalInLevel > 24 ? null : (next.completedInLevel, next.totalInLevel),
      emblem: switch (entry.path) {
        '/roadmap' => lesson == null ? '道' : lessonEmblem(lesson),
        '/srs' => '復',
        _ => null,
      },
      cta: switch (entry.path) {
        '/roadmap' => 'Xem lộ trình',
        '/srs' => 'Bắt đầu ôn',
        _ => 'Mở',
      },
      trailing: entry.trailing?.call(context),
      onTap: () => context.push(next == null ? entry.path : '${entry.path}?level=${next.level}'),
    );
  }

  /// Màn thử không lắp `HomeProvider` thì thẻ chỉ có nhãn.
  static NextLesson? _nextLesson(BuildContext context) {
    try {
      return context.select<HomeProvider, NextLesson?>((home) => home.nextLesson.valueOrNull);
    } on ProviderNotFoundException {
      return null;
    }
  }
}

/// Nhóm đầu: lưới hai cột (bốn cột trên màn rộng) các ô có khung icon màu.
class _EntryGrid extends StatelessWidget {
  const _EntryGrid({required this.entries});

  final List<AppNavEntry> entries;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 4 : 2;
        // Từng hàng cao bằng ô cao nhất của nó: chữ phóng to thì ô cao theo,
        // không tràn, và hai ô cạnh nhau không lệch đáy.
        return Column(
          children: [
            for (var start = 0; start < entries.length; start += columns) ...[
              if (start > 0) const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + columns; i++) ...[
                      if (i > start) const SizedBox(width: 10),
                      Expanded(child: i < entries.length ? _tile(context, entries[i]) : const SizedBox.shrink()),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      });

  Widget _tile(BuildContext context, AppNavEntry entry) => HubTile(
        label: entry.label,
        subtitle: entry.subtitle,
        icon: entry.icon,
        lineIcon: _lineIcons[entry.path],
        color: entry.color,
        // `push`, không `go`: `go` thay cả ngăn xếp nên nút Back của Android ở
        // trang con không còn gì để quay về và đóng app.
        onTap: () => context.push(entry.path),
        trailing: entry.trailing?.call(context),
      );
}

/// Các nhóm sau: một thẻ giấy chứa các dòng ngăn bằng đường kẻ mảnh.
class _EntryList extends StatelessWidget {
  const _EntryList({required this.entries});

  final List<AppNavEntry> entries;

  @override
  Widget build(BuildContext context) => CozyPanel(
        radius: 18,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (index, entry) in entries.indexed)
              HubListRow(
                label: entry.label,
                subtitle: entry.subtitle,
                icon: entry.icon,
                lineIcon: _lineIcons[entry.path],
                divider: index > 0,
                trailing: entry.trailing?.call(context),
                onTap: () => context.push(entry.path),
              ),
          ],
        ),
      );
}
