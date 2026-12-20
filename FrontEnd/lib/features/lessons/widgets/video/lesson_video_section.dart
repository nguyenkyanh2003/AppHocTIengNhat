import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../models/lesson_video.dart';
import 'lesson_transcript_view.dart';
import 'lesson_video_player.dart';
import 'video_study_panel.dart';

/// Khối "Video bài học": chọn video, xem video và đọc lời thoại chạy theo.
///
/// Video và lời thoại luôn cùng nằm trong tầm nhìn: màn rộng đặt lời thoại
/// bên phải video, màn hẹp đặt lời thoại trong một khung cuộn riêng ngay dưới
/// video. Lời thoại không bao giờ dàn dài theo trang — cuộn xuống đọc mà video
/// trôi khỏi màn hình thì không còn "xem kèm lời thoại" nữa.
///
/// Trình phát chỉ được tạo khi người học bấm phát (hoặc chạm một câu thoại).
/// Trước đó chỉ là khung chờ vẽ bằng Flutter: mở bài không tải vài MB video,
/// và trên web trang cuộn mượt vì chưa có thẻ `<video>` nào phải dời theo
/// từng khung hình cuộn.
class LessonVideoSection extends StatefulWidget {
  const LessonVideoSection({super.key, required this.videos, this.pinned = false, this.hint});

  final List<LessonVideo> videos;

  /// Lấp đầy khung cao xác định: video đứng yên ở trên, chỉ phần lời thoại bên
  /// dưới cuộn. Dùng ở phiên học trên điện thoại — trang cuộn cả khối thì kéo
  /// xuống đọc lời thoại là video trôi mất.
  final bool pinned;

  /// Câu hướng dẫn đứng trên lời thoại khi [pinned].
  final String? hint;

  /// Thanh điều khiển dưới video và khoảng cách quanh nó.
  static const double _controlsHeight = 64;

  /// Lời thoại thấp hơn mức này thì không đọc được, thà để trang cuộn.
  static const double _minPanelHeight = 170;

  /// Video hẹp hơn mức này thì không còn nhìn ra cảnh.
  static const double _minPinnedVideoWidth = 240;

  /// Bề rộng video để cả video lẫn lời thoại cùng vừa khung [constraints];
  /// `null` khi khung quá thấp (điện thoại xoay ngang) nên không ghim được.
  static double? pinnedVideoWidth(BoxConstraints constraints) {
    final room = (constraints.maxHeight - _controlsHeight - _minPanelHeight) * 16 / 9;
    final width = room < constraints.maxWidth ? room : constraints.maxWidth;
    return width < _minPinnedVideoWidth ? null : width;
  }

  /// Dưới bề rộng này thì xếp dọc: hai cột sẽ làm khung video quá nhỏ.
  static const double twoColumnMinWidth = 840;

  /// Chiều cao khung lời thoại khi xếp dọc, tính theo màn hình để video phía
  /// trên vẫn còn chỗ.
  static double stackedTranscriptHeight(double screenHeight) =>
      (screenHeight * 0.4).clamp(220.0, 420.0);

  @override
  State<LessonVideoSection> createState() => _LessonVideoSectionState();
}

class _LessonVideoSectionState extends State<LessonVideoSection> {
  VideoPlayerController? _controller;

  /// Dòng lời thoại đang được nói.
  ///
  /// Tách riêng khỏi `setState` vì vị trí phát đổi vài chục lần mỗi giây:
  /// dựng lại cả bảng lời thoại theo từng nhịp đó làm giao diện giật. Ở đây
  /// chỉ phát tín hiệu khi **đổi dòng**, nên bảng dựng lại vài lần mỗi video.
  final ValueNotifier<int?> _activeLine = ValueNotifier<int?>(null);

  /// Lớp chữ đang bật (日本語 / Roma-ji / Tiếng Việt), dùng chung cho bảng lời
  /// thoại và phụ đề toàn màn hình: người học đã tắt tiếng Việt để tự luyện
  /// thì vào toàn màn hình nó cũng không tự bật lại.
  final ValueNotifier<Set<TranscriptLayer>> _layers =
      ValueNotifier({...TranscriptLayer.values});

  /// Câu then chốt đang được phát lại ở phần "Mẫu câu", và lúc phải dừng.
  /// Phát một câu chỉ phát đúng đoạn của câu đó rồi tự dừng — như nghe lại
  /// một câu trong sách nói.
  final ValueNotifier<TranscriptLine?> _playingPhrase = ValueNotifier(null);
  Duration? _phraseEnd;

  int _index = 0;
  bool _ready = false;
  String? _error;

  LessonVideo get _video => widget.videos[_index];

  @override
  void dispose() {
    _controller?.removeListener(_syncActiveLine);
    _controller?.dispose();
    _activeLine.dispose();
    _layers.dispose();
    _playingPhrase.dispose();
    super.dispose();
  }

  void _syncActiveLine() {
    final controller = _controller;
    if (controller == null) return;

    final position = controller.value.position;
    final index = activeTranscriptIndex(_video.transcript, position);
    if (index != _activeLine.value) _activeLine.value = index;

    final phraseEnd = _phraseEnd;
    if (phraseEnd != null && position >= phraseEnd) {
      _stopPhrase();
      controller.pause();
    }
  }

  void _stopPhrase() {
    _phraseEnd = null;
    _playingPhrase.value = null;
  }

  /// Phát lại đúng đoạn của một câu then chốt, mở trình phát nếu chưa mở.
  Future<void> _playPhrase(TranscriptLine line) async {
    _phraseEnd = _video.endOf(line);
    _playingPhrase.value = line;
    final controller = _controller;
    if (controller == null) return _open(_index, startAt: line.start);
    await controller.seekTo(line.start);
    await controller.play();
  }

  /// Câu đang nói, hoặc câu gần nhất đã qua khi đang ở khoảng lặng; `-1`
  /// khi video chưa tới câu đầu tiên.
  int _currentLine(VideoPlayerController controller) {
    final active = _activeLine.value;
    if (active != null) return active;
    final position = controller.value.position;
    return _video.transcript.lastIndexWhere((line) => line.start <= position);
  }

  /// Nhảy tới câu cách câu hiện tại [offset] câu (0 là nghe lại) rồi phát.
  Future<void> _seekLine(int offset) async {
    final controller = _controller;
    final lines = _video.transcript;
    if (controller == null || lines.isEmpty) return;
    _stopPhrase();
    final target =
        (_currentLine(controller) + offset).clamp(0, lines.length - 1);
    await controller.seekTo(lines[target].start);
    await controller.play();
  }

  /// Chọn cảnh khác. Chưa phát gì thì chỉ đổi khung chờ; đang xem thì mở
  /// luôn cảnh mới và phát tiếp.
  void _select(int index) {
    _stopPhrase();
    if (_controller == null) {
      setState(() => _index = index);
    } else {
      _open(index);
    }
  }

  /// Chạm một câu thoại: tua tới câu đó, mở trình phát nếu chưa mở.
  Future<void> _seekTo(Duration position) async {
    _stopPhrase();
    final controller = _controller;
    if (controller == null) return _open(_index, startAt: position);
    await controller.seekTo(position);
    await controller.play();
  }

  /// Mở video thứ [index] rồi phát ngay — chỉ được gọi từ thao tác của người
  /// học (bấm phát, chọn cảnh, chạm câu thoại), nên trình duyệt cho phát có
  /// tiếng.
  Future<void> _open(int index, {Duration? startAt}) async {
    final previous = _controller;
    final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videos[index].playbackUrl));

    previous?.removeListener(_syncActiveLine);
    controller.addListener(_syncActiveLine);
    _activeLine.value = null;

    setState(() {
      _index = index;
      _controller = controller;
      _ready = false;
      _error = null;
    });
    // Dọn controller cũ **sau** khi đã thay vào state, để không có khung hình
    // nào trỏ tới controller đã huỷ.
    await previous?.dispose();

    try {
      await controller.initialize();
      // Vị trí phát đổi liên tục nên chỉ vẽ lại phần cần: lời thoại lắng nghe
      // controller qua `ValueListenableBuilder` ở dưới.
      if (!mounted || _controller != controller) return;
      setState(() => _ready = true);
      if (startAt != null) await controller.seekTo(startAt);
      await controller.play();
    } catch (_) {
      // Người học đã chuyển sang cảnh khác trong lúc chờ: lỗi của cảnh cũ
      // không được đè lên cảnh đang xem.
      if (!mounted || _controller != controller) return;
      setState(() => _error = 'Không mở được video này.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.videos.isEmpty) return const SizedBox.shrink();

    final controller = _controller;
    final textTheme = Theme.of(context).textTheme;

    final screen = controller == null
        ? LessonVideoPoster(
            duration: _video.duration,
            onPlay: () {
              _stopPhrase();
              _open(_index);
            },
          )
        : LessonVideoPlayer(
            controller: controller,
            isReady: _ready,
            errorMessage: _error,
            onRetry: () => _open(_index),
            fullscreenCaption: ValueListenableBuilder<int?>(
              valueListenable: _activeLine,
              builder: (context, active, _) =>
                  ValueListenableBuilder<Set<TranscriptLayer>>(
                valueListenable: _layers,
                builder: (context, layers, _) => TranscriptCaption(
                  line: active == null ? null : _video.transcript[active],
                  layers: layers,
                ),
              ),
            ),
            navigation: _video.transcript.isEmpty
                ? null
                : TranscriptNavigation(
                    previous: () => _seekLine(-1),
                    replay: () => _seekLine(0),
                    next: () => _seekLine(1),
                  ),
          );
    final source = _video.source == null
        ? null
        : Text('Nguồn: ${_video.source!}', style: textTheme.labelSmall);

    VideoStudyPanel panelOf({bool compact = false, Widget? intro}) => VideoStudyPanel(
          key: ValueKey(_video.url),
          video: _video,
          activeLine: _activeLine,
          playingPhrase: _playingPhrase,
          layers: _layers,
          onSeek: _seekTo,
          onPlayPhrase: _playPhrase,
          compact: compact,
          intro: intro,
        );

    if (widget.pinned) {
      return LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: LessonVideoSection.pinnedVideoWidth(constraints) ?? constraints.maxWidth,
                child: screen,
              ),
            ),
            Expanded(
              child: panelOf(
                compact: true,
                intro: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppGap.sm,
                    if (_video.description != null) ...[_VideoGoal(text: _video.description!), AppGap.sm],
                    if (widget.hint case final hint?)
                      Text(hint, style: textTheme.bodySmall?.copyWith(color: context.colors.textSecondary)),
                    if (source != null) ...[AppGap.xs, source],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final player = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        screen,
        AppGap.sm,
        Text(_video.title, style: textTheme.titleMedium),
        if (source != null) ...[AppGap.xs, source],
      ],
    );
    final panel = panelOf();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.videos.length > 1) ...[
          _VideoPicker(
            videos: widget.videos,
            selected: _index,
            onSelected: _select,
          ),
          AppGap.lg,
        ],
        if (_video.description != null) ...[
          _VideoGoal(text: _video.description!),
          AppGap.md,
        ],
        // Video không có gì học kèm thì không dựng khung trống bên cạnh;
        // video đứng một mình, rộng vừa tầm mắt, kèm một dòng nói rõ vì sao.
        if (!_video.hasStudyContent)
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: AppContentWidth.reading),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [player, AppGap.sm, const _NoTranscriptNote()],
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= LessonVideoSection.twoColumnMinWidth;
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    player,
                    AppGap.lg,
                    SizedBox(
                      height: LessonVideoSection.stackedTranscriptHeight(
                          MediaQuery.sizeOf(context).height),
                      child: panel,
                    ),
                  ],
                );
              }

              // Khung học cao bằng khung video 16:9 cộng thanh điều khiển và
              // tên cảnh, để hai cột kết thúc cùng một đường ngang.
              const gap = AppSpacing.lg;
              final playerWidth = (constraints.maxWidth - gap) * 6 / 11;
              final panelHeight = playerWidth * 9 / 16 + 120;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: player),
                  const SizedBox(width: gap),
                  Expanded(
                    flex: 5,
                    child: SizedBox(height: panelHeight, child: panel),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Mục tiêu "làm được gì" của cảnh, đứng trên video như tiêu đề của bài tập.
class _VideoGoal extends StatelessWidget {
  const _VideoGoal({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.flag_outlined, size: 20, color: context.colors.primary),
        AppGap.sm,
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    );
  }
}

class _NoTranscriptNote extends StatelessWidget {
  const _NoTranscriptNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.subtitles_off_outlined,
            size: 16, color: context.colors.textSecondary),
        AppGap.xs,
        Expanded(
          child: Text(
            'Video này chưa có lời thoại chạy theo video.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _VideoPicker extends StatelessWidget {
  const _VideoPicker({
    required this.videos,
    required this.selected,
    required this.onSelected,
  });

  final List<LessonVideo> videos;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var index = 0; index < videos.length; index++)
          ChoiceChip(
            showCheckmark: false,
            avatar: videos[index].isReview
                ? const Icon(Icons.replay_circle_filled_outlined)
                : null,
            label: Text(switch (sceneNumber(videos, index)) {
              final number? => '$number. ${videos[index].title}',
              null => videos[index].title,
            }),
            selected: index == selected,
            onSelected: (_) => onSelected(index),
          ),
      ],
    );
  }
}
