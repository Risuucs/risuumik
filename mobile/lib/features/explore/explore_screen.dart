import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/empty_state.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/models.dart';
import '../../sources/source_error.dart';
import '../comic/providers.dart';
import 'explore_controller.dart';
import 'widgets/comic_card.dart';
import 'widgets/content_toggle.dart';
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
  var _type = ContentType.comic;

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
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => ExploreFilterSheet(
        query: ref.read(exploreQueryProvider),
        onSort: (sort) {
          ref.read(exploreQueryProvider.notifier).setSort(sort);
          Navigator.pop(sheet);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    ref.listen(exploreQueryProvider, (previous, next) {
      if (next.query == _search.text.trim()) return;
      _timer?.cancel();
      _search.text = next.query;
    });
    // Sumber yang dipilih bisa saja baru dimatikan.
    final selected =
        state.sources.any((s) => s.id == _sourceId) ? _sourceId : null;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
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
                  onChanged: _onChanged,
                  onSubmitted: _apply,
                  onClear: () {
                    _search.clear();
                    _apply('');
                  },
                  onFilter: _openFilter,
                ),
                SourceChips(
                  sources: state.sources,
                  selected: selected,
                  onSelected: (id) => setState(() => _sourceId = id),
                ),
                Expanded(child: _body(state, selected)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Center(
                child: ContentToggle(
                  selected: _type,
                  onSelected: (type) => setState(() => _type = type),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(ExploreState state, String? selected) {
    if (_type == ContentType.novel) {
      return const EmptyState(
        icon: Icons.article_outlined,
        message: 'Fitur Novel segera hadir',
      );
    }
    if (!state.ready) {
      return const SkeletonGrid();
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
            // Ruang supaya baris terbawah tidak tertutup pil KOMIK/NOVEL.
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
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
          children: [
            if (error is ChallengeError)
              IconButton(
                tooltip: 'Buka di browser',
                icon: const Icon(Icons.open_in_browser),
                onPressed: () => launchUrl(
                  error.url,
                  mode: LaunchMode.externalApplication,
                ),
              ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }

  Widget _noSources() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 80),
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
