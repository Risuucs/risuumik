import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../explore_controller.dart';

class ExploreSearchRow extends StatelessWidget {
  const ExploreSearchRow({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) => TextField(
                key: const Key('cari-explore'),
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari dari semua sumber...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: onClear,
                        ),
                  filled: true,
                  fillColor: AppColors.card,
                  isDense: true,
                  border: border,
                  enabledBorder: border,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: 'Filter',
            onPressed: onFilter,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
    );
  }
}

/// Hanya urutan: adapter belum mendukung filter genre atau status.
class ExploreFilterSheet extends StatelessWidget {
  const ExploreFilterSheet({
    super.key,
    required this.query,
    required this.onSort,
  });

  final ExploreQuery query;
  final ValueChanged<ExploreSort> onSort;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Urutan', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<ExploreSort>(
              segments: const [
                ButtonSegment(
                  value: ExploreSort.popular,
                  label: Text('Populer'),
                ),
                ButtonSegment(value: ExploreSort.latest, label: Text('Terbaru')),
              ],
              selected: {query.sort},
              onSelectionChanged: query.query.isNotEmpty
                  ? null
                  : (value) => onSort(value.first),
            ),
            if (query.query.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Saat mencari, urutan ditentukan oleh sumber.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
