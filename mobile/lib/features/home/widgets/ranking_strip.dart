import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/skeleton.dart';
import '../../../sources/models.dart';
import '../../../sources/source_adapter.dart';
import '../../../sources/ui/cover_image.dart';
import '../../comic/providers.dart';

const _kStripHeight = 226.0;
const _kCardWidth = 128.0;
const _kCoverHeight = 166.0;

const _kRankingTabs = <({RankingTab tab, String label})>[
  (tab: RankingTab.recommended, label: 'Rekomendasi'),
  (tab: RankingTab.daily, label: 'Rank Harian'),
  (tab: RankingTab.weekly, label: 'Rank Mingguan'),
  (tab: RankingTab.allTime, label: 'Rank All Time'),
];

class RankingStrip extends ConsumerStatefulWidget {
  const RankingStrip({super.key});

  @override
  ConsumerState<RankingStrip> createState() => _RankingStripState();
}

class _RankingStripState extends ConsumerState<RankingStrip> {
  RankingTab _activeTab = RankingTab.recommended;
  bool _hasLoadedAny = false;

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(homeRankingProvider(_activeTab));
    final currentResult = feedAsync.value;
    if (currentResult != null && currentResult.items.isNotEmpty) {
      _hasLoadedAny = true;
    }

    if (!_hasLoadedAny &&
        !feedAsync.isLoading &&
        !feedAsync.hasError &&
        (currentResult == null || currentResult.items.isEmpty)) {
      return const SizedBox.shrink();
    }

    final usedFallback = currentResult?.usedFallback ?? false;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Peringkat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (usedFallback) ...[
                const SizedBox(width: 8),
                const Text(
                  'MangaDex (darurat)',
                  style: TextStyle(fontSize: 11, color: AppColors.textDim),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _kRankingTabs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _TabPill(
                    label: _kRankingTabs[i].label,
                    selected: _activeTab == _kRankingTabs[i].tab,
                    onTap: () {
                      final tab = _kRankingTabs[i].tab;
                      if (_activeTab != tab) {
                        setState(() => _activeTab = tab);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _kStripHeight,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: feedAsync.when<Widget>(
                loading: () => _RankingSkeleton(
                  key: ValueKey('ranking-skeleton-${_activeTab.name}'),
                ),
                error: (error, _) => Center(
                  key: ValueKey('ranking-error-${_activeTab.name}'),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Gagal memuat peringkat.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(homeRankingProvider(_activeTab)),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
                data: (result) {
                  if (result.items.isEmpty) {
                    return Center(
                      key: ValueKey('ranking-empty-${_activeTab.name}'),
                      child: const Text(
                        'Belum ada peringkat untuk tab ini.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    key: ValueKey('ranking-data-${_activeTab.name}'),
                    scrollDirection: Axis.horizontal,
                    itemCount: result.items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => _RankedComicCard(
                      rank: index + 1,
                      comic: result.items[index],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.cardRaised,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _RankingSkeleton extends StatelessWidget {
  const _RankingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat peringkat',
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => const SizedBox(
          width: _kCardWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: _kCardWidth, height: _kCoverHeight, radius: 12),
              SizedBox(height: 8),
              Skeleton(width: 108, height: 12, radius: 4),
              SizedBox(height: 6),
              Skeleton(width: 72, height: 10, radius: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankedComicCard extends StatelessWidget {
  const _RankedComicCard({
    required this.rank,
    required this.comic,
  });

  final int rank;
  final ComicSummary comic;

  Color _rankColor() => switch (rank) {
        1 => AppColors.star,
        2 => AppColors.accent,
        3 => const Color(0xFFFB923C),
        _ => AppColors.text,
      };

  @override
  Widget build(BuildContext context) {
    final cover = comic.cover;
    final latest = comic.latestChapter;

    return Pressable(
      child: SizedBox(
        width: _kCardWidth,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(comicPath(comic)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _kCardWidth,
                height: _kCoverHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (cover != null)
                        CoverImage(sourceId: comic.sourceId, url: cover)
                      else
                        const ColoredBox(
                          color: AppColors.cardRaised,
                          child: Center(
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.textDim,
                            ),
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00000000),
                              Color(0xC80B0F17),
                            ],
                            stops: [0.5, 1.0],
                          ),
                        ),
                      ),
                      if (latest != null && latest.isNotEmpty)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.background.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              latest,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 8,
                        bottom: 2,
                        child: Text(
                          '$rank',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: _rankColor(),
                            height: 1.0,
                            shadows: const [
                              Shadow(
                                color: Color(0xE60B0F17),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                comic.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
