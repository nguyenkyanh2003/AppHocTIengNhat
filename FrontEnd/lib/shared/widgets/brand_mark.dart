import 'package:flutter/material.dart';

import '../../app/app_brand.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'yuzu_mascot.dart';

/// Biểu tượng của app: mèo Yuzu ló đầu trên nền sage, cùng hình với biểu tượng
/// cài trên máy. Màu cố định ở cả chế độ sáng lẫn tối, như một tấm ảnh.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  /// Trong khung vẽ của dáng ló đầu, con mèo chỉ chiếm gần nửa bề ngang và nằm
  /// lệch xuống dưới: phóng to rồi kéo lên để đầu mèo lấp đầy ô nhỏ.
  static const double _zoom = 1.55;
  static const double _lift = 0.38;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: size * (1 - _zoom) / 2,
                top: -size * _lift,
                child: YuzuMascot(pose: YuzuPose.peek, size: size * _zoom, semanticLabel: ''),
              ),
            ],
          ),
        ),
      );
}

/// Biểu tượng, tên app và (nếu đủ chỗ) câu giới thiệu đứng cạnh nhau.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.markSize = 44, this.nameSize = AppTypography.headline, this.tagline = true});

  final double markSize;
  final double nameSize;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        BrandMark(size: markSize),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(appName,
                  style: AppTypography.ui(
                      size: nameSize, weight: FontWeight.w900, color: colors.textPrimary, height: 1.15)),
              if (tagline)
                Text(appTagline,
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall,
                        weight: FontWeight.w600,
                        color: colors.textSecondary,
                        height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }
}
