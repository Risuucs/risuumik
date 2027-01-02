import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/empty_state.dart';
import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/source_error.dart';
import '../../sources/ui/challenge_webview_screen.dart';
import '../comic/providers.dart';
import 'explore_controller.dart';
import 'widgets/comic_card.dart';
import 'widgets/explore_header.dart';
import 'widgets/search_row.dart';
import 'widgets/source_chips.dart';

const _debounce = Duration(milliseconds: 500);
const _sourcesPath = '/pengaturan/sumber';
const _importPath = '/pengaturan/sumber/impor';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  Timer? _timer;
  String? _sourceId;
  var _columns = 3;

  @override
  void initState() {
    super.initState();
    // Pencarian bisa datang dari Beranda sebelum layar ini dibuat.
    _search.text = ref.read(exploreQueryProvider).query;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _apply(String value) {
    _timer?.cancel();
    ref.read(exploreQueryProvider.notifier).setQuery(value);
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => _apply(value));
  }

  void _openFilter() {
    final sources = ref.read(exploreProvider).sources;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => ExploreFilterSheet(
        query: ref.read(exploreQueryProvider),
        activeSources: [
          for (final s in sources) (id: s.id, name: s.name),
        ],
        onApply: (draft) {
          ref.read(exploreQueryProvider.notifier).applyFilter(
                sort: draft.sort,
                type: draft.type,
                status: draft.status,
                language: draft.language,
                selectedGenres: draft.selectedGenres,
                activeSourceIds: draft.activeSourceIds,
              );
          if (_sourceId != null &&
              draft.activeSourceIds.isNotEmpty &&
              !draft.activeSourceIds.contains(_sourceId)) {
            setState(() => _sourceId = null);
          }
          Navigator.pop(sheet);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final query = ref.watch(exploreQueryProvider);
    ref.listen(exploreQueryProvider, (previous, next) {
      if (next.query == _search.text.trim()) return;
      _timer?.cancel();
      _search.text = next.query;
    });
    final visibleSources = state.filteredSources;
    // Sumber yang dipilih bisa saja baru dimatikan atau disaring.
    final selected =
        visibleSources.any((s) => s.id == _sourceId) ? _sourceId : null;
    final showGenreNote = query.selectedGenres.isNotEmpty &&
        (selected == null
            ? visibleSources.any((s) => s.id != 'mangadex')
            : selected != 'mangadex');
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ExploreHeader(
              sourceCount: state.sources.length,
              columns: _columns,
              onToggleColumns: () =>
                  setState(() => _columns = _columns == 3 ? 2 : 3),
              onSources: () => context.push(_sourcesPath),
              onRefresh: () =>
                  ref.read(exploreProvider.notifier).refresh(),
            ),
            ExploreSearchRow(
              controller: _search,
              filterCount: query.activeFilterCount,
              onChanged: _onChanged,
              onSubmitted: _apply,
              onClear: () {
                _search.clear();
                _apply('');
              },
              onFilter: _openFilter,
            ),
            SourceChips(
              sources: visibleSources,
              selected: selected,
              onSelected: (id) => setState(() => _sourceId = id),
            ),
            if (showGenreNote)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Filter genre penuh tersedia di MangaDex; sumber lain disaring dari metadata yang ada.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _body(state, selected),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(ExploreState state, String? selected) {
    if (!state.ready) {
      return const SkeletonGrid(key: ValueKey('explore-skeleton'));
    }
    if (state.sources.isEmpty) return _noSources();

    final items = state.items(selected);
    final loading = state.loading(selected);
    final failures = state.failures(selected);
    final controller = ref.read(exploreProvider.notifier);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 600) {
          controller.loadMore(selected);
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: controller.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            for (final f in failures)
              SliverToBoxAdapter(child: _failure(f.source.name, f.error, () {
                controller.retry(f.source);
              })),
            if (items.isEmpty && loading)
              const SliverFillRemaining(
                child: SkeletonGrid(),
              )
            else if (items.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  message: 'Tidak ada komik',
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.66,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => ExploreComicCard(
                      item: items[i],
                      onTap: () => context.push(comicPath(items[i].comic)),
                    ),
                    childCount: items.length,
                  ),
                ),
              ),
              if (loading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Skeleton(width: double.infinity, height: 72),
                  ),
                )
              else if (state.hasNext(selected))
                SliverToBoxAdapter(
                  child: Center(
                    child: TextButton(
                      onPressed: () => controller.loadMore(selected),
                      child: const Text('Muat lagi'),
                    ),
                  ),
                ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }

  Widget _failure(String name, SourceError error, VoidCallback onRetry) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.warning_amber_rounded),
        title: Text('$name: ${error.message}'),
        trailing: Wrap(
          spacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (error is ChallengeError) ...[
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 34),
                ),
                onPressed: () async {
                  final ok = await openChallengeVerification(
                    context,
                    url: error.url,
                    sourceName: name,
                  );
                  if (ok && mounted) onRetry();
                },
                child: const Text('Verifikasi'),
              ),
              IconButton(
                tooltip: 'Buka di browser',
                icon: const Icon(Icons.open_in_browser),
                onPressed: () => launchUrl(
                  error.url,
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }

  Widget _noSources() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          const EmptyState(
            icon: Icons.public_off_rounded,
            message: 'Belum ada sumber aktif',
          ),
          FilledButton(
            onPressed: () => context.push(_sourcesPath),
            child: const Text('Atur sumber'),
          ),
          TextButton(
            onPressed: () => context.push(_importPath),
            child: const Text('Impor sumber'),
          ),
        ],
      ),
    );
  }
}
