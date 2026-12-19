import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/widgets/content_pane.dart';
import '../../models/lesson_video.dart';
import '../video/lesson_video_section.dart';

/// Một video của bài: một cảnh tình huống, hoặc video ôn tập cuối chủ đề.
///
/// Mỗi video là một bước riêng, nên video dừng ngay khi người học đi tiếp và
/// một bài nhiều cảnh vẫn được chia thành từng phần ngắn.
///
/// Tự lo việc cuộn: màn hẹp ghim video ở trên và chỉ cuộn lời thoại, nên màn
/// học không bọc bước này trong vùng cuộn như các bước khác.
class StudyVideoStep extends StatefulWidget {
  const StudyVideoStep({super.key, required this.video});

  final LessonVideo video;

  @override
  State<StudyVideoStep> createState() => _StudyVideoStepState();
}

class _StudyVideoStepState extends State<StudyVideoStep> {
  /// Xoay máy đổi giữa hai bố cục: giữ nguyên trình phát đang chạy.
  final GlobalKey _section = GlobalKey();

  LessonVideo get video => widget.video;

  /// Chỉ video **có nội dung học kèm** (lời thoại, bảng từ) mới cần khung rộng
  /// để khung học nằm cạnh video. Video không có gì kèm đứng trong khung đọc.
  double get _maxWidth => studyVideoWidth(video);

  String get _hint {
    final lead = video.isReview
        ? 'Xem lại các mẫu câu của cả chủ đề trước khi sang phần hội thoại.'
        : 'Xem cảnh này trước để thấy tình huống diễn ra thế nào.';
    return video.transcript.isEmpty ? lead : '$lead Chạm vào một câu thoại để nghe lại đúng đoạn đó.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, constraints) {
      const margin = EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0);
      final pane = constraints.deflate(margin);
      final pinned = video.hasStudyContent &&
          pane.maxWidth < LessonVideoSection.twoColumnMinWidth &&
          LessonVideoSection.pinnedVideoWidth(pane) != null;
      if (pinned) {
        return Padding(
          padding: margin,
          child: LessonVideoSection(key: _section, videos: [video], pinned: true, hint: _hint),
        );
      }
      return SingleChildScrollView(
        primary: false,
        child: ContentPane(
          maxWidth: _maxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_hint, style: textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary)),
              AppGap.lg,
              LessonVideoSection(key: _section, videos: [video]),
            ],
          ),
        ),
      );
    });
  }
}

/// Bề rộng nội dung của bước video; chân màn học thẳng hàng theo nó.
double studyVideoWidth(LessonVideo video) =>
    video.hasStudyContent ? AppContentWidth.detail : AppContentWidth.reading;
