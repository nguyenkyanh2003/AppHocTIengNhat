import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/kana.dart';

/// Hiragana hay Katakana: bộ chọn dạng viên trên nền giấy, ô đang chọn nổi
/// lên màu giấy sáng. Hai ô chia đều và cao theo chữ, nên phóng cỡ chữ hệ
/// thống thì nhãn xuống dòng chứ không tràn khỏi nút.
class KanaScriptToggle extends StatelessWidget {
  const KanaScriptToggle({super.key, required this.selected, required this.onChanged});

  final KanaScript selected;
  final ValueChanged<KanaScript> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final script in KanaScript.values)
              Expanded(
                child: _ScriptTab(script: script, selected: script == selected, onTap: () => onChanged(script)),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScriptTab extends StatelessWidget {
  const _ScriptTab({required this.script, required this.selected, required this.onTap});

  final KanaScript script;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        decoration: BoxDecoration(
          color: selected ? colors.surface : colors.surfaceVariant,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected ? [BoxShadow(color: colors.border, blurRadius: 0, spreadRadius: 1)] : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
                child: Center(
                  child: Text(
                    '${script.label} ${script.native}',
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      size: 13,
                      weight: selected ? FontWeight.w800 : FontWeight.w700,
                      color: selected ? colors.textPrimary : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
