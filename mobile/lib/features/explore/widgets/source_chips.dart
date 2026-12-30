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
    final still = MediaQuery.disableAnimationsOf(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _chip(null, 'Semua', still: still),
          for (final s in sources) _chip(s.id, s.name, still: still),
        ],
      ),
    );
  }

  Widget _chip(String? id, String label, {required bool still}) {
    final active = id == selected;
    final fg = active ? Colors.white : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: active,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('chip-${id ?? 'semua'}'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => onSelected(id),
            child: AnimatedContainer(
              duration: still ? Duration.zero : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: active ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (active) ...[
                    const Icon(Icons.circle, size: 7, color: Colors.white),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
