import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/listening_topics.dart';
import 'listening_audio.dart';

/// Khối nghe của một câu hỏi: nút phát lớn, đoạn dài bao lâu, và nút nghe chậm.
/// Bấm lại khi đang phát thì dừng; bấm lần nữa thì nghe lại từ đầu đoạn.
class ListeningPlayer extends StatelessWidget {
  const ListeningPlayer({super.key, required this.audio, required this.url, required this.label});

  final ListeningAudio audio;
  final String url;

  /// "Nghe đoạn 2".
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final active = audio.isActive(url);
        final loading = active && audio.status == ListeningAudioStatus.loading;
        final duration = audio.durationOf(url);
        final status = audio.failedOn(url)
            ? 'Không mở được âm thanh. Bấm để thử lại.'
            : loading
                ? 'Đang mở…'
                : active
                    ? 'Đang phát · bấm để dừng'
                    : '${duration == null ? '' : '${listeningDuration(duration)} · '}nghe bao nhiêu lần cũng được';

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceVariant,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              ListeningPlayButton(audio: audio, url: url, size: 56, tooltip: label),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary)),
                    const SizedBox(height: 2),
                    Semantics(
                      liveRegion: true,
                      child: Text(status,
                          style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary, height: 1.35)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SpeedToggle(audio: audio),
            ],
          ),
        );
      },
    );
  }
}

/// Nút tròn phát/dừng một đoạn; dùng cả ở câu hỏi lẫn ở lời thoại khi xem lại.
class ListeningPlayButton extends StatelessWidget {
  const ListeningPlayButton({
    super.key,
    required this.audio,
    required this.url,
    required this.tooltip,
    this.size = 40,
  });

  final ListeningAudio audio;
  final String url;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final active = audio.isActive(url);
        final loading = active && audio.status == ListeningAudioStatus.loading;
        final label = active ? 'Dừng' : tooltip;
        return Tooltip(
          message: label,
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            onTap: () => audio.toggle(url),
            child: Material(
              color: active ? colors.action : colors.surface,
              shape: CircleBorder(side: BorderSide(color: active ? colors.action : colors.border, width: 1.5)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => audio.toggle(url),
                child: SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: loading
                        ? SizedBox.square(
                            dimension: size * 0.4,
                            child: CircularProgressIndicator(strokeWidth: 2, color: colors.onAction),
                          )
                        : LineIcon(
                            active ? CozyIcon.pause : CozyIcon.play,
                            size: size * 0.42,
                            color: active ? colors.onAction : colors.primary,
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SpeedToggle extends StatelessWidget {
  const _SpeedToggle({required this.audio});

  final ListeningAudio audio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final slow = audio.isSlow;
    final label = slow ? 'Đang nghe chậm. Bấm để về tốc độ thường' : 'Nghe chậm';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: slow,
        label: label,
        excludeSemantics: true,
        onTap: audio.toggleSpeed,
        child: Material(
          color: slow ? colors.tint : colors.surface,
          shape: StadiumBorder(side: BorderSide(color: slow ? colors.primary : colors.border, width: 1.5)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: audio.toggleSpeed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52, minHeight: 40),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(slow ? '0.75×' : '1×',
                      style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
