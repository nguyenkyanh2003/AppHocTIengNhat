import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/async_view.dart';
import '../models/news_reading.dart';
import 'reading_text.dart';

/// Những gì bản đọc cần từ màn: bật/tắt furigana, mở tấm tra, thử tải lại.
class ReaderActions {
  const ReaderActions({
    required this.furigana,
    required this.onToggleFurigana,
    required this.onLookup,
    required this.onRetry,
    this.fontScale = 1,
    this.onCycleFontSize,
  });

  final bool furigana;
  final VoidCallback onToggleFurigana;
  final Future<void> Function(ReadingSegment segment) onLookup;
  final Future<void> Function() onRetry;

  /// Hệ số cỡ chữ bài đọc (nhỏ / vừa / lớn), riêng cho chữ Nhật trong bài.
  final double fontScale;

  /// Đổi vòng cỡ chữ; `null` thì thanh trên không hiện nút "A a".
  final VoidCallback? onCycleFontSize;
}

/// Kiểu chữ của bản đọc: chữ Nhật cỡ đọc thoải mái, tiêu đề mục đậm hơn.
TextStyle readerStyle(BuildContext context, {int? headingLevel, double scale = 1}) {
  final base = AppTypography.japaneseBody(color: context.colors.textPrimary);
  final style = switch (headingLevel) {
    null => base.copyWith(fontWeight: FontWeight.w400),
    0 => base.copyWith(fontSize: AppTypography.headline, fontWeight: FontWeight.w700),
    1 || 2 => base.copyWith(fontSize: AppTypography.title + 2, fontWeight: FontWeight.w700),
    _ => base.copyWith(fontSize: AppTypography.title, fontWeight: FontWeight.w700),
  };
  return style.copyWith(fontSize: (style.fontSize ?? AppTypography.subtitle) * scale);
}

/// Nội dung bài. Có bản đọc thì chữ chạm được để tra, kèm furigana; đang tải,
/// lỗi hay bài không có chữ để tra thì đọc bằng HTML gốc như trước.
class NewsArticleBody extends StatelessWidget {
  const NewsArticleBody({super.key, required this.html, required this.reading, required this.actions});

  final String html;
  final ViewState<NewsReading> reading;
  final ReaderActions actions;

  @override
  Widget build(BuildContext context) {
    final note = AppTypography.ui(size: 13, color: context.colors.textSecondary);
    return switch (reading) {
      ViewData(:final value) when value.hasText => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReaderBar(actions: actions),
            AppGap.md,
            for (final block in value.blocks) _block(context, block),
          ],
        ),
      ViewFailure() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorStateView(
              compact: true,
              message: 'Chưa mở được chế độ chạm để tra từ. Bài vẫn đọc được bên dưới.',
              onRetry: actions.onRetry,
            ),
            _HtmlBody(html),
          ],
        ),
      ViewLoading() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Text('Đang chuẩn bị chế độ chạm để tra từ…', style: note), _HtmlBody(html)],
        ),
      _ => _HtmlBody(html),
    };
  }

  Widget _block(BuildContext context, ReadingBlock block) => switch (block) {
        ReadingTextBlock(:final segments, :final headingLevel) => Padding(
            padding: EdgeInsets.only(
              top: headingLevel == null ? 0 : AppSpacing.md,
              bottom: AppSpacing.md,
            ),
            child: ReadingText(
              segments: segments,
              style: readerStyle(context, headingLevel: headingLevel, scale: actions.fontScale),
              furigana: actions.furigana,
              onLookup: actions.onLookup,
            ),
          ),
        ReadingImage(:final url) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: ClipRRect(
              borderRadius: AppRadius.mdAll,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ),
      };
}

/// Gợi ý cách dùng và công tắc furigana, ngay trên đầu bài.
class _ReaderBar extends StatelessWidget {
  const _ReaderBar({required this.actions});

  final ReaderActions actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Text('Chạm vào từ gạch chân để tra nghĩa',
            style: AppTypography.ui(size: 13, weight: FontWeight.w600, color: colors.textSecondary)),
        FuriganaToggle(value: actions.furigana, onChanged: actions.onToggleFurigana),
      ],
    );
  }
}

/// Viên "Furigana" kèm công tắc nhỏ: bật thì rãnh sage, nút tròn trượt sang phải.
class FuriganaToggle extends StatelessWidget {
  const FuriganaToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      toggled: value,
      button: true,
      label: 'Furigana',
      excludeSemantics: true,
      onTap: onChanged,
      child: Material(
        color: colors.surface,
        shape: StadiumBorder(side: BorderSide(color: colors.border)),
        child: InkWell(
          onTap: onChanged,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Furigana',
                      style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textPrimary)),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: AppDurations.normal,
                    curve: Curves.easeOut,
                    width: 38,
                    height: 24,
                    padding: const EdgeInsets.all(3),
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: value ? colors.action : colors.border,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
                    ),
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

class _HtmlBody extends StatelessWidget {
  const _HtmlBody(this.html);

  final String html;

  @override
  Widget build(BuildContext context) => Html(
        data: html,
        style: {
          'body': Style(margin: Margins.zero),
          'p': Style(fontSize: FontSize(AppTypography.body), lineHeight: LineHeight.number(1.6)),
          'h1': Style(fontSize: FontSize(AppTypography.title)),
          'h2': Style(fontSize: FontSize(AppTypography.subtitle)),
          'h3': Style(fontSize: FontSize(AppTypography.body)),
          'img': Style(display: Display.block, margin: Margins.symmetric(vertical: AppSpacing.md)),
        },
      );
}
