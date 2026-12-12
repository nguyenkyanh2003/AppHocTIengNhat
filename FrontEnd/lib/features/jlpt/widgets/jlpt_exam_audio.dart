import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../../core/audio/audio_source_resolver.dart';

/// Trình phát file nghe của đề thi: một file một lúc, tạm dừng rồi nghe tiếp đúng chỗ.
///
/// Nguồn phát do adapter theo nền tảng quyết định: trình duyệt phát thẳng từ
/// URL, nền tảng có hệ thống tệp thì tải về thư mục tạm rồi phát từ tệp. Màn
/// thi không cần biết `File` hay `DeviceFileSource` là gì. Mỗi URL chỉ tải một lần.
class JlptExamAudio extends ChangeNotifier {
  JlptExamAudio({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _player.onPlayerStateChanged.listen((state) => _set(() => isPlaying = state == PlayerState.playing));
    _player.onDurationChanged.listen((value) => _set(() => duration = value));
    _player.onPositionChanged.listen((value) => _set(() => position = value));
    _player.onPlayerComplete.listen((_) {
      // Nghe hết thì trình phát nhả nguồn ra; bấm lại là nạp lại từ đầu.
      _loadedUrl = null;
      _set(() {
        isPlaying = false;
        position = Duration.zero;
      });
    });
  }

  final AudioPlayer _player;
  final Map<String, Source> _sources = {};
  String? _loadedUrl;
  bool _disposed = false;

  bool isPlaying = false;
  bool isLoading = false;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;

  /// Phát hoặc tạm dừng file [url]. Lỗi ném ra để màn báo cho người thi.
  Future<void> toggle(String url, String fileName) async {
    if (isPlaying) {
      await _player.pause();
      return;
    }
    if (_loadedUrl == url) {
      await _player.resume();
      return;
    }
    _set(() => isLoading = true);
    try {
      final source = _sources[url] ??= await resolveAudioSource(url: url, fileName: fileName);
      await _player.stop();
      await _player.setSource(source);
      _loadedUrl = url;
      await _player.resume();
    } finally {
      _set(() => isLoading = false);
    }
  }

  Future<void> seek(Duration to) => _player.seek(to);

  void _set(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _player.dispose();
    super.dispose();
  }
}
