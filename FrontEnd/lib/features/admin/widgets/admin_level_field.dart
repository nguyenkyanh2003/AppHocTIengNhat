import 'package:flutter/material.dart';

import '../../lessons/models/lesson_level.dart';

/// Ô chọn cấp JLPT trong các form quản trị.
class AdminLevelField extends StatelessWidget {
  const AdminLevelField({super.key, required this.value, required this.onChanged, this.label = 'Cấp độ'});

  final String? value;
  final ValueChanged<String> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      style: Theme.of(context).textTheme.bodyLarge,
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [for (final level in kJlptLevels) DropdownMenuItem(value: level, child: Text(level))],
      onChanged: (level) {
        if (level != null) onChanged(level);
      },
    );
  }
}
