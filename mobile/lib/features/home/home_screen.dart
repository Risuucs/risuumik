import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/empty_state.dart';
import '../../core/ui/pressable.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/models.dart';
import '../../sources/ui/cover_image.dart';
import '../auth/providers.dart';
import '../comic/providers.dart';
import '../review/widgets/rating_card.dart';
import 'widgets/account_header.dart';
import 'widgets/chat_preview.dart';
import 'widgets/guest_invite.dart';
import 'widgets/home_search.dart';
import 'widgets/ranking_strip.dart';
import 'widgets/recent_reads.dart';
import 'widgets/spotlight_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);
    final id = userId.value;
    return Scaffold(
      appBar: AppBar(title: const Text('RisuuMik')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const HomeSearch(),
          const SizedBox(height: 12),
          if (userId.hasValue && id == null) ...[
            const GuestInvite(),
          ] else if (id != null) ...[
            // Kunci per akun: ganti akun membuang tampilan akun lama.
            AccountHeader(key: ValueKey('header-$id'), userId: id),
            const SizedBox(height: 16),
            ChatPreview(key: ValueKey('chat-$id'), userId: id),
            RecentReads(key: ValueKey('baca-$id')),
          ],
          const SizedBox(height: 24),
          const SpotlightCarousel(),
          const SizedBox(height: 24),
          const RankingStrip(),
          const SizedBox(height: 24),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: ref.watch(homeComicsProvider).when<Widget>(
                  loading: () => const Column(
                    key: ValueKey('home-comics-skeleton'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 96, height: 18, radius: 6),
                      SizedBox(height: 10),
                      SkeletonGrid(columns: 3, count: 3),
                    ],
                  ),
                  error: (error, _) => Column(
                    key: const ValueKey('home-comics-error'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gagal memuat komik: $error'),
                      TextButton(
                        onPressed: () => ref.invalidate(homeComicsProvider),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                  data: (comics) =>
                      comics.popular.isEmpty && comics.latest.isEmpty
                          ? const SizedBox(
                              key: ValueKey('home-comics-empty'),
                              height: 240,
                              child: EmptyState(
                                icon: Icons.menu_book_rounded,
                                message: 'Belum ada komik',
                              ),
                            )
                          : Column(
                              key: const ValueKey('home-comics-data'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ComicRow('Populer', comics.popular),
                                const SizedBox(height: 20),
                                _ComicRow('Terbaru', comics.latest),
                              ],
                            ),
                ),
          ),
          const SizedBox(height: 24),
          const RatingCard(),
        ],
      ),
    );
  }
}

class _ComicRow extends StatelessWidget {
  const _ComicRow(this.title, this.comics);

  final String title;
  final List<ComicSummary> comics;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 210,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: comics.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final comic = comics[i];
              final cover = comic.cover;
              return Pressable(
                child: SizedBox(
                  width: 110,
                  child: InkWell(
                    onTap: () => context.push(comicPath(comic)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 110,
                            height: 160,
                            child: cover == null
                                ? const Icon(Icons.menu_book_rounded)
                                : CoverImage(
                                    sourceId: comic.sourceId,
                                    url: cover,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          comic.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
