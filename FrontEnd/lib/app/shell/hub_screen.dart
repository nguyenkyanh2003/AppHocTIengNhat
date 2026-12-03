import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/content_pane.dart';
import '../../shared/widgets/hub_tile.dart';
import '../theme/app_tokens.dart';
import 'app_navigation.dart';

/// Trang hub của một đích đến: lối đi chính, rồi các mục con gom theo nhóm.
///
/// Một màn hình duy nhất phục vụ mọi nhóm (`/study`, `/review`, `/account`,
/// `/admin`) vì chúng chỉ khác nhau ở dữ liệu, không khác nhau ở bố cục.
///
/// Trước đây mọi mục là một ô cùng cỡ trong một lưới phẳng — hub Tài khoản có
/// mười ô như vậy. Giới hạn bộ nhớ làm việc là bốn mục một nhóm, nên mỗi hub
/// giờ có nhiều nhất một mục đề cử và các nhóm có tiêu đề.
///
/// Số cột tính từ **bề rộng vùng nội dung** (`LayoutBuilder`), không từ bề
/// rộng cửa sổ — ở đây rail đã chiếm chỗ rồi.
class HubScreen extends StatelessWidget {
  const HubScreen({super.key, required this.destinationPath});

  final String destinationPath;

  @override
  Widget build(BuildContext context) {
    final destination = AppNavigation.destinations(context)
        .firstWhere((d) => d.path == destinationPath);
    final footer = destination.footer;
    final featured = destination.featured;
    final groups = destination.groups;

    return Scaffold(
      appBar: AppBar(title: Text(destination.label)),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final padding = ContentPane.paddingFor(
              constraints.maxWidth,
              maxWidth: AppContentWidth.dashboard,
            );
            final usable = constraints.maxWidth - padding.horizontal;
            final columns = usable ~/ 280 < 1 ? 1 : usable ~/ 280;
            final grid = SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              // Chiều cao cố định thay cho tỉ lệ: tỉ lệ làm ô cao vống lên
              // khi cột rộng ra, còn nội dung ô thì không đổi.
              mainAxisExtent: _tileExtent(context),
            );
            final sides = padding.copyWith(top: 0, bottom: 0);
            final slivers = <Widget>[];

            // Khoảng trống phía trên khối kế tiếp: lề trang cho khối đầu, rồi
            // một khoảng lớn giữa các nhóm. Tiêu đề nhóm nhận khoảng lớn đó và
            // chỉ cách lưới của nó một khoảng nhỏ, nên nó đọc ra là thuộc về
            // nhóm bên dưới chứ không lơ lửng giữa hai nhóm.
            var top = padding.top;

            if (featured != null) {
              slivers.add(SliverPadding(
                padding: sides.copyWith(top: top),
                sliver:
                    SliverToBoxAdapter(child: _FeatureTile(entry: featured)),
              ));
              top = AppSpacing.xl;
            }

            for (final group in groups.entries) {
              if (group.key case final title?) {
                slivers.add(SliverPadding(
                  padding: sides.copyWith(top: top, bottom: AppSpacing.sm),
                  sliver: SliverToBoxAdapter(child: _GroupHeader(title)),
                ));
                top = 0;
              }
              slivers.add(SliverPadding(
                padding: sides.copyWith(top: top),
                sliver: SliverGrid(
                  gridDelegate: grid,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _EntryTile(entry: group.value[i]),
                    childCount: group.value.length,
                  ),
                ),
              ));
              top = AppSpacing.xl;
            }

            // Ô hành động (Đăng xuất) tách khỏi các mục điều hướng bằng một
            // khoảng lớn, nhưng vẫn đúng kích thước một ô của lưới.
            slivers.add(SliverPadding(
              padding: padding.copyWith(
                  top: footer == null ? 0 : AppSpacing.xxl),
              sliver: footer == null
                  ? const SliverToBoxAdapter(child: SizedBox.shrink())
                  : SliverGrid(
                      gridDelegate: grid,
                      delegate: SliverChildListDelegate([footer(context)]),
                    ),
            ));

            return CustomScrollView(slivers: slivers);
          },
        ),
      ),
    );
  }
}

/// Chiều cao một ô hub.
///
/// Ô gồm hai phần: khung (biểu tượng 44px + lề) **không** giãn, và phần chữ
/// (một dòng tiêu đề + tối đa hai dòng mô tả) **có** giãn theo cỡ chữ hệ
/// thống. Cố định cả ô ở 92px làm nội dung tràn ngay khi người dùng phóng cỡ
/// chữ lên, nên chỉ phần chữ được nhân theo `textScaler`.
double _tileExtent(BuildContext context) {
  const iconBox = 44.0;
  const textBlock = 54.0; // 1 dòng titleMedium + 2 dòng bodySmall
  final scaled = MediaQuery.textScalerOf(context).scale(textBlock);
  final content = scaled > iconBox ? scaled : iconBox;
  return content + AppSpacing.card.vertical + AppSpacing.sm;
}

/// Tiêu đề một nhóm mục.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(color: context.colors.textSecondary),
    );
  }
}

/// Lối đi chính của hub.
class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.entry});

  final AppNavEntry entry;

  @override
  Widget build(BuildContext context) {
    return HubFeatureTile(
      label: entry.label,
      subtitle: entry.subtitle,
      icon: entry.icon,
      onTap: () => context.push(entry.path),
      trailing: entry.trailing?.call(context),
    );
  }
}

/// Ô dẫn tới trang của một mục con.
class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final AppNavEntry entry;

  @override
  Widget build(BuildContext context) {
    return HubTile(
      label: entry.label,
      subtitle: entry.subtitle,
      icon: entry.icon,
      color: entry.color,
      // `push`, không `go`: `go` thay cả ngăn xếp nên nút Back của Android ở
      // trang con không còn gì để quay về và đóng luôn app.
      onTap: () => context.push(entry.path),
      trailing: entry.trailing?.call(context),
    );
  }
}
