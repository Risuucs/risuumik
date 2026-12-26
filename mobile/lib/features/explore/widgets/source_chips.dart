import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../sources/source_adapter.dart';

class SourceChips extends StatelessWidget {
  const SourceChips({
    super.key,
    required this.sources,
    required this.selected,
    required this.onSelected,
  });

  final List<ComicSourceAdapter> sources;

  /// null = Semua.
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _chip(null, 'Semua'),
          for (final s in sources) _chip(s.id, s.name),
        ],
      ),
    );
  }

  Widget _chip(String? id, String label) {
    final active = id == selected;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: Key('chip-${id ?? 'semua'}'),
        showCheckmark: false,
        avatar: active
            ? const Icon(Icons.circle, size: 8, color: AppColors.accent)
            : null,
        label: Text(label),
        selected: active,
        selectedColor: AppColors.cardRaised,
        backgroundColor: AppColors.card,
        side: BorderSide(
          color: active ? AppColors.accent : AppColors.border,
        ),
        shape: const StadiumBorder(),
        onSelected: (value) => onSelected(id),
      ),
    );
  }
}
