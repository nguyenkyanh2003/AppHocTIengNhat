import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/yuzu_mascot.dart';

/// Lời chào đầu màn đăng nhập và đăng ký: một câu lớn canh trái, một câu nhỏ
/// màu mực phụ — như lời chủ quán, không phải tiêu đề biểu mẫu.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  /// "Chào buổi sáng." … "Chào buổi tối." theo giờ trên máy.
  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    final part = switch (hour) {
      < 4 => 'tối',
      < 11 => 'sáng',
      < 13 => 'trưa',
      < 18 => 'chiều',
      _ => 'tối',
    };
    return 'Chào buổi $part.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title,
              style: AppTypography.ui(
                  size: 32, weight: FontWeight.w800, color: colors.textPrimary, height: 1.2, letterSpacing: -0.4)),
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary, height: 1.5)),
      ],
    );
  }
}

/// Tấm "thẻ học" chứa biểu mẫu: giấy ngà bo 22, lỗ bấm vé ở góc, nhãn viết
/// hoa gạch nét đứt — và mèo Yuzu ló đầu qua mép trên.
class AuthTicket extends StatelessWidget {
  const AuthTicket({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  static const double _mascot = 150;

  /// Phần mèo nhô lên khỏi mép thẻ.
  static const double _rise = 118;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _rise),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(label, size: 12),
                const SizedBox(height: 10),
                const DashedRule(),
                const SizedBox(height: 18),
                child,
              ],
            ),
          ),
        ),
        // Lỗ bấm vé: chấm màu nền xuyên qua thẻ.
        Positioned(
          top: _rise + 14,
          right: 18,
          child: ExcludeSemantics(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: colors.background,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: YuzuMascot(pose: YuzuPose.peek, size: _mascot, semanticLabel: 'Mèo Yuzu ló đầu chào bạn'),
          ),
        ),
      ],
    );
  }
}

/// Ô nhập kiểu dòng kẻ vở: nhãn luôn nằm trên, gạch dưới 2px, đậm sage khi
/// đang gõ. Dùng chung cho đăng nhập và đăng ký.
InputDecoration authFieldDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? helper,
  Widget? suffix,
}) {
  final colors = context.colors;
  UnderlineInputBorder line(Color color) =>
      UnderlineInputBorder(borderSide: BorderSide(color: color, width: 2));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 2,
    suffixIcon: suffix,
    filled: false,
    isDense: true,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: const EdgeInsets.fromLTRB(2, 12, 2, 10),
    labelStyle: AppTypography.ui(size: 15, weight: FontWeight.w700, color: colors.textSecondary),
    floatingLabelStyle: AppTypography.ui(size: 15, weight: FontWeight.w700, color: colors.textSecondary),
    hintStyle: AppTypography.ui(size: AppTypography.body, color: colors.textDisabled),
    border: line(colors.border),
    enabledBorder: line(colors.border),
    focusedBorder: line(colors.primary),
    errorBorder: line(colors.readable(colors.error)),
    focusedErrorBorder: line(colors.readable(colors.error)),
  );
}

/// Kiểu chữ người dùng gõ vào ô: 17 đậm, mực chính.
TextStyle authFieldText(BuildContext context) =>
    AppTypography.ui(size: 17, weight: FontWeight.w700, color: context.colors.textPrimary);
