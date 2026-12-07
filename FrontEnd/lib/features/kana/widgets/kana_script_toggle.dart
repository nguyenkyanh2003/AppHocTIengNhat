import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/kana.dart';

/// Hiragana hay Katakana. Hai ô cao theo chữ, không dùng `SegmentedButton` cao
/// cố định, để phóng cỡ chữ hệ thống không làm nhãn tràn khỏi nút.
class KanaScriptToggle extends StatelessWidget {
  const KanaScriptToggle({super.key, required this.selected, required this.onChanged});

  final KanaScript selected;
  final ValueChanged<KanaScript> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, script) in KanaScript.values.indexed) ...[
          if (index > 0) AppGap.sm,
          Expanded(child: _ScriptTile(script: script, selected: script == selected, onTap: () => onChanged(script))),
        ],
      ],
    );
  }
}

class _ScriptTile extends StatelessWidget {
  const _ScriptTile({required this.script, required this.selected, required this.onTap});

  final KanaScript script;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: selected ? calm.green : calm.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.pillAll,
          side: BorderSide(color: selected ? calm.green : calm.cardBorder),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
              child: Center(
                child: Text(
                  '${script.label} ${script.native}',
                  textAlign: TextAlign.center,
                  style: AppTypography.ui(
                      size: 14, weight: FontWeight.w800, color: selected ? calm.onGreen : calm.textPrimary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
