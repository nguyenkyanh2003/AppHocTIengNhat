import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';

/// Khung ô nhập dùng chung cho form bộ thẻ và thẻ.
InputDecoration flashcardInputDecoration({required String label, String? hint, required IconData icon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
    );

/// Kiểm ô bắt buộc: trống thì trả [message].
FormFieldValidator<String> requiredText(String message) =>
    (value) => value == null || value.trim().isEmpty ? message : null;

/// Ô ghi chú nhỏ ở form thẻ.
class FlashcardInfoNote extends StatelessWidget {
  const FlashcardInfoNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.tint,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: context.colors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: context.colors.primaryStrong),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textPrimary, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút gửi form, hiện vòng xoay khi [loading].
class FlashcardSubmitButton extends StatelessWidget {
  const FlashcardSubmitButton({super.key, required this.label, required this.loading, required this.onPressed});

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CozyPrimaryButton(label: label, busy: loading, onPressed: onPressed),
    );
  }
}
