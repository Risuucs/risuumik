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
    this.filterCount = 0,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: AppColors.border),
    );
    final filterButton = IconButton.outlined(
      key: const Key('tombol-filter'),
      tooltip: 'Filter',
      onPressed: onFilter,
      icon: const Icon(Icons.tune_rounded),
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
          if (filterCount > 0)
            Badge(
              label: Text('$filterCount'),
              backgroundColor: AppColors.primary,
              textColor: Colors.white,
              child: filterButton,
            )
          else
            filterButton,
        ],
      ),
    );
  }
}

typedef ExploreFilterSource = ({String id, String name});

typedef ExploreFilterDraft = ({
  ExploreSort sort,
  String? type,
  String? status,
  String? language,
  List<String> selectedGenres,
  List<String> activeSourceIds,
});

/// Sheet filter & urutan Explore yang lengkap mengikuti versi web.
class ExploreFilterSheet extends StatefulWidget {
  const ExploreFilterSheet({
    super.key,
    required this.query,
    required this.onApply,
    this.activeSources = const [],
  });

  final ExploreQuery query;
  final ValueChanged<ExploreFilterDraft> onApply;
  final List<ExploreFilterSource> activeSources;

  @override
  State<ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<ExploreFilterSheet> {
  late ExploreSort _sort = widget.query.sort;
  late String? _type = widget.query.type;
  late String? _status = widget.query.status;
  late String? _language = widget.query.language;
  late final Set<String> _selectedGenres = {...widget.query.selectedGenres};
  late final Set<String> _activeSourceIds = {...widget.query.activeSourceIds};

  void _reset() {
    setState(() {
      _sort = ExploreSort.popular;
      _type = null;
      _status = null;
      _language = null;
      _selectedGenres.clear();
      _activeSourceIds.clear();
    });
  }

  void _toggleGenre(String genre) {
    setState(() {
      if (!_selectedGenres.add(genre)) {
        _selectedGenres.remove(genre);
      }
    });
  }

  void _toggleSource(String id) {
    setState(() {
      if (!_activeSourceIds.add(id)) {
        _activeSourceIds.remove(id);
      }
    });
  }

  bool get _hasNonMangaDexSelected {
    if (widget.activeSources.isEmpty) return false;
    final selected = _activeSourceIds.isEmpty
        ? widget.activeSources
        : [
            for (final s in widget.activeSources)
              if (_activeSourceIds.contains(s.id)) s,
          ];
    return selected.any((s) => s.id != 'mangadex');
  }

  @override
  Widget build(BuildContext context) {
    final searching = widget.query.query.isNotEmpty;
    final still = MediaQuery.disableAnimationsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Filter & Urutan',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Tutup',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                          onTap: () =>
                              setState(() => _sort = ExploreSort.popular),
                        ),
                        _FilterPill(
                          label: 'Terbaru',
                          active: _sort == ExploreSort.latest,
                          enabled: !searching,
                          still: still,
                          onTap: () =>
                              setState(() => _sort = ExploreSort.latest),
                        ),
                        _FilterPill(
                          label: 'Rating tertinggi',
                          active: _sort == ExploreSort.rating,
                          enabled: !searching,
                          still: still,
                          onTap: () =>
                              setState(() => _sort = ExploreSort.rating),
                        ),
                        _FilterPill(
                          label: 'A–Z',
                          active: _sort == ExploreSort.title,
                          enabled: !searching,
                          still: still,
                          onTap: () =>
                              setState(() => _sort = ExploreSort.title),
                        ),
                      ],
                    ),
                    if (searching) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Saat mencari, urutan ditentukan oleh sumber.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                          label: 'Semua',
                          active: _type == null,
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _type = null),
                        ),
                        _FilterPill(
                          label: 'Manga',
                          active: _type == 'manga',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _type = 'manga'),
                        ),
                        _FilterPill(
                          label: 'Manhwa',
                          active: _type == 'manhwa',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _type = 'manhwa'),
                        ),
                        _FilterPill(
                          label: 'Manhua',
                          active: _type == 'manhua',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _type = 'manhua'),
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
                          label: 'Semua',
                          active: _status == null,
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _status = null),
                        ),
                        _FilterPill(
                          label: 'Ongoing',
                          active: _status == 'ongoing',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _status = 'ongoing'),
                        ),
                        _FilterPill(
                          label: 'Tamat',
                          active: _status == 'completed',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _status = 'completed'),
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
                          label: 'Semua',
                          active: _language == null,
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _language = null),
                        ),
                        _FilterPill(
                          label: 'Indonesia',
                          active: _language == 'id',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _language = 'id'),
                        ),
                        _FilterPill(
                          label: 'Inggris',
                          active: _language == 'en',
                          enabled: true,
                          still: still,
                          onTap: () => setState(() => _language = 'en'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('Sumber aktif'),
                    const SizedBox(height: 8),
                    if (widget.activeSources.isEmpty)
                      const Text(
                        'Belum ada sumber aktif.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textMuted),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterPill(
                            label: 'Semua',
                            active: _activeSourceIds.isEmpty,
                            enabled: true,
                            still: still,
                            onTap: () =>
                                setState(() => _activeSourceIds.clear()),
                          ),
                          for (final source in widget.activeSources)
                            _FilterPill(
                              label: source.name,
                              active: _activeSourceIds.contains(source.id),
                              enabled: true,
                              still: still,
                              onTap: () => _toggleSource(source.id),
                            ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      _selectedGenres.isEmpty
                          ? 'Genre'
                          : 'Genre (${_selectedGenres.length})',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final genre in kExploreGenres)
                          _FilterPill(
                            label: genre,
                            active: _selectedGenres.contains(genre),
                            enabled: true,
                            still: still,
                            onTap: () => _toggleGenre(genre),
                          ),
                      ],
                    ),
                    if (_hasNonMangaDexSelected) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Catatan: Filter genre penuh diterapkan oleh MangaDex. Sumber lain disaring dari metadata yang tersedia.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('filter-reset'),
                      onPressed: _reset,
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('filter-terapkan'),
                      onPressed: () {
                        widget.onApply((
                          sort: _sort,
                          type: _type,
                          status: _status,
                          language: _language,
                          selectedGenres: [
                            for (final g in kExploreGenres)
                              if (_selectedGenres.contains(g)) g,
                          ],
                          activeSourceIds: [
                            for (final s in widget.activeSources)
                              if (_activeSourceIds.contains(s.id)) s.id,
                          ],
                        ));
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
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
