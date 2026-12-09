import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

enum ListeningAudioStatus { idle, loading, playing, failed }

/// Trình phát của một lượt nghe: mỗi đoạn là một file mp3, phát từ đầu tới
/// hết, bấm lại khi đang phát thì dừng — như nghe lại một bài trong sách nói.
///
/// Mỗi lúc chỉ giữ một file: đổi sang đoạn khác thì đóng file cũ. File chỉ
/// được mở ở lần bấm nghe đầu tiên — trình duyệt chỉ cho phát có tiếng sau
/// thao tác của người học, và màn mở ra không tốn mạng tải âm thanh.
class ListeningAudio extends ChangeNotifier {
  ListeningAudio({VideoPlayerController Function(Uri url)? open}) : _open = open ?? VideoPlayerController.networkUrl;

  final VideoPlayerController Function(Uri url) _open;

  VideoPlayerController? _controller;
  String? _url;
  ListeningAudioStatus _status = ListeningAudioStatus.idle;
  double _speed = 1;
  final Map<String, Duration> _durations = {};
  bool _disposed = false;

  /// Tốc độ chậm cho người mới: đủ chậm để tách từ, chưa méo giọng.
  static const slowSpeed = 0.75;

  ListeningAudioStatus get status => _status;
  double get speed => _speed;
  bool get isSlow => _speed < 1;

  /// [url] đang được phát (hoặc đang mở để phát).
  bool isActive(String url) =>
      _url == url && (_status == ListeningAudioStatus.playing || _status == ListeningAudioStatus.loading);

  bool failedOn(String url) => _url == url && _status == ListeningAudioStatus.failed;

  /// Độ dài của đoạn, biết sau lần mở đầu tiên.
  Duration? durationOf(String url) => _durations[url];

  /// Đang phát [url] thì dừng, không thì phát từ đầu.
  Future<void> toggle(String url) => isActive(url) ? stop() : play(url);

  Future<void> play(String url) async {
    _set(ListeningAudioStatus.loading, url: url);
    final controller = await _controllerFor(url);
    if (_disposed || _url != url) return;
    if (controller == null) return _set(ListeningAudioStatus.failed, url: url);
    await controller.setPlaybackSpeed(_speed);
    await controller.seekTo(Duration.zero);
    await controller.play();
    if (_disposed || _url != url) return;
    _set(ListeningAudioStatus.playing, url: url);
  }

  Future<VideoPlayerController?>? _opening;
  String? _openingUrl;

  /// Trình phát của [url]; bấm nhiều lần lúc đang mở thì dùng chung một lần mở.
  Future<VideoPlayerController?> _controllerFor(String url) {
    if (_openingUrl == url && _opening != null) return _opening!;
    _openingUrl = url;
    return _opening = _switchTo(url);
  }

  Future<void> stop() async {
    await _controller?.pause();
    if (_status == ListeningAudioStatus.playing || _status == ListeningAudioStatus.loading) {
      _set(ListeningAudioStatus.idle);
    }
  }

  /// Đổi giữa tốc độ thường và chậm; đang phát thì đổi ngay trên đoạn đang nghe.
  Future<void> toggleSpeed() async {
    _speed = isSlow ? 1 : slowSpeed;
    if (_status == ListeningAudioStatus.playing) await _controller?.setPlaybackSpeed(_speed);
    if (!_disposed) notifyListeners();
  }

  Future<VideoPlayerController?> _switchTo(String url) async {
    await _close();
    final controller = _open(Uri.parse(url));
    try {
      await controller.initialize();
    } catch (_) {
      // Không chờ: nền tảng không tạo được trình phát thì dispose() chờ mãi,
      // nút phát kẹt ở "Đang mở…" thay vì báo lỗi cho bấm thử lại.
      controller.dispose().ignore();
      // Bấm lại thì thử mở lại.
      if (_openingUrl == url) _opening = _openingUrl = null;
      return null;
    }
    if (_disposed || _openingUrl != url) {
      await controller.dispose();
      return null;
    }
    _durations[url] = controller.value.duration;
    controller.addListener(_watchEnd);
    return _controller = controller;
  }

  Future<void> _close() async {
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_watchEnd);
    await controller?.dispose();
  }

  /// Hết đoạn (hoặc lỗi giữa chừng) thì về trạng thái chờ, để nút phát hiện lại.
  void _watchEnd() {
    final value = _controller?.value;
    if (value == null || _status != ListeningAudioStatus.playing) return;
    if (value.hasError) return _set(ListeningAudioStatus.failed);
    if (value.isCompleted || (!value.isPlaying && value.duration > Duration.zero && value.position >= value.duration)) {
      _set(ListeningAudioStatus.idle);
    }
  }

  void _set(ListeningAudioStatus status, {String? url}) {
    if (_disposed) return;
    if (url != null) _url = url;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _controller?.removeListener(_watchEnd);
    _controller?.dispose();
    super.dispose();
  }
}
