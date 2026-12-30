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

/// Sheet filter & urutan Explore yang rapi mengikuti desain web.
class ExploreFilterSheet extends StatefulWidget {
  const ExploreFilterSheet({
    super.key,
    required this.query,
    required this.onSort,
    this.activeSources = const [],
  });

  final ExploreQuery query;
  final ValueChanged<ExploreSort> onSort;
  final List<String> activeSources;

  @override
  State<ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<ExploreFilterSheet> {
  late ExploreSort _sort = widget.query.sort;

  @override
  Widget build(BuildContext context) {
    final searching = widget.query.query.isNotEmpty;
    final still = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Filter & Urutan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Tutup',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _SectionLabel('Urutan'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Populer',
                  active: _sort == ExploreSort.popular,
                  enabled: !searching,
                  still: still,
                  onTap: () => setState(() => _sort = ExploreSort.popular),
                ),
                _FilterPill(
                  label: 'Terbaru',
                  active: _sort == ExploreSort.latest,
                  enabled: !searching,
                  still: still,
                  onTap: () => setState(() => _sort = ExploreSort.latest),
                ),
              ],
            ),
            if (searching) ...[
              const SizedBox(height: 8),
              const Text(
                'Saat mencari, urutan ditentukan oleh sumber.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: 16),
            const _SectionLabel('Tipe'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Semua Tipe',
                  active: true,
                  enabled: true,
                  still: still,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Status'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Semua Status',
                  active: true,
                  enabled: true,
                  still: still,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Bahasa'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Semua Bahasa',
                  active: true,
                  enabled: true,
                  still: still,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Sumber aktif'),
            const SizedBox(height: 8),
            if (widget.activeSources.isEmpty)
              const Text(
                'Belum ada sumber aktif.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in widget.activeSources)
                    _FilterPill(
                      label: name,
                      active: true,
                      enabled: true,
                      still: still,
                      onTap: () {},
                    ),
                ],
              ),
            const SizedBox(height: 16),
            const _SectionLabel('Genre'),
            const SizedBox(height: 8),
            const Text(
              'Filter genre, tipe, status, dan bahasa mengikuti dukungan masing-masing sumber.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: searching
                        ? null
                        : () => setState(() => _sort = ExploreSort.popular),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: searching ? () => Navigator.pop(context) : () => widget.onSort(_sort),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Terapkan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.enabled,
    required this.still,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool enabled;
  final bool still;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? (enabled ? AppColors.primary : AppColors.cardRaised)
        : AppColors.cardRaised;
    final border = active
        ? (enabled ? AppColors.primary : AppColors.border)
        : AppColors.border;
    final fg = active
        ? (enabled ? Colors.white : AppColors.textMuted)
        : (enabled ? AppColors.textMuted : AppColors.textDim);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
