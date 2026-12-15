import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/widgets/content_pane.dart';
import '../../../../shared/widgets/cozy_controls.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../models/lesson_study_step.dart';
import '../../providers/lesson_study_session.dart';

class StudyBottomBar extends StatelessWidget {
  const StudyBottomBar({super.key, required this.session, required this.maxWidth, required this.onContinue});

  final LessonStudySession session;
  final double maxWidth;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final nextIsFinish = session.steps[session.index + 1].kind == StudyStepKind.finish;
    final label = session.index == 0
        ? 'Bắt đầu học'
        : !session.canContinue
            ? 'Trả lời hết để tiếp tục'
            : nextIsFinish
                ? 'Hoàn thành bài học'
                : 'Tiếp tục';

    return ContentPane(
      maxWidth: maxWidth,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, AppSpacing.xl),
      child: Row(
        children: [
          if (session.index > 0) ...[
            CozySquareButton(icon: CozyIcon.arrowLeft, tooltip: 'Bước trước', onPressed: session.back),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: CozyPrimaryButton(
              label: label,
              height: 56,
              trailingIcon: nextIsFinish || !session.canContinue ? null : CozyIcon.arrowRight,
              leadingIcon: nextIsFinish ? CozyIcon.flag : null,
              onPressed: session.canContinue ? onContinue : null,
            ),
          ),
        ],
      ),
    );
  }
}
