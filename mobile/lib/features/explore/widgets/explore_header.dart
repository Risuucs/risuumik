import 'package:flutter/material.dart';

import '../../../core/theme.dart';

class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.sourceCount,
    required this.columns,
    required this.onToggleColumns,
    required this.onSources,
    required this.onRefresh,
  });

  final int sourceCount;
  final int columns;
  final VoidCallback onToggleColumns;
  final VoidCallback onSources;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.explore_rounded, color: AppColors.text),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explore',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Katalog Lintas Sumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton.outlined(
            visualDensity: VisualDensity.compact,
            tooltip: 'Ganti jumlah kolom',
            color: AppColors.accent,
            onPressed: onToggleColumns,
            icon: Icon(columns == 3
                ? Icons.grid_view_rounded
                : Icons.view_module_rounded),
          ),
          const SizedBox(width: 6),
          Badge(
            label: Text('$sourceCount'),
            backgroundColor: AppColors.accent,
            textColor: AppColors.background,
            child: IconButton.outlined(
              visualDensity: VisualDensity.compact,
              tooltip: 'Sumber',
              onPressed: onSources,
              icon: const Icon(Icons.public_rounded),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.outlined(
            visualDensity: VisualDensity.compact,
            tooltip: 'Muat ulang',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}
