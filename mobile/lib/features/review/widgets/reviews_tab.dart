import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../../core/ui/user_avatar.dart';
import '../../admin/admin_rules.dart';
import '../../chat/chat_controller.dart';
import '../../chat/chat_messages.dart';
import '../../level/title_badge.dart';
import '../../moderation/moderation_providers.dart';
import '../../social/profile_link.dart';
import '../review_providers.dart';
import '../review_repository.dart';
import '../review_rules.dart';
import 'review_sheet.dart';

/// Tab Statistik & Ulasan di `/komunitas?tab=ulasan`.
class ReviewsTab extends ConsumerStatefulWidget {
  const ReviewsTab({super.key});

  @override
  ConsumerState<ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends ConsumerState<ReviewsTab> {
  int _filter = 0;
  bool _showAll = false;
  final _removedIds = <String>{};

  void _pickFilter(int star) {
    setState(() {
      _filter = _filter == star && star != 0 ? 0 : star;
      _showAll = false;
    });
  }

  Future<void> _refresh() async {
    _removedIds.clear();
    ref.invalidate(reviewSummaryProvider);
    ref.invalidate(reviewListProvider);
    ref.invalidate(myReviewProvider);
    await Future.wait([
      ref.read(reviewSummaryProvider.future).catchError(
            (_) => (average: null, count: 0, totalDownloads: 0),
          ),
      ref
          .read(reviewListProvider.future)
          .catchError((_) => const <PublicReview>[]),
    ]);
  }

  Future<void> _adminDelete(PublicReview review) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus ulasan pengguna lain?'),
        content: const Text('Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('admin-hapus-ulasan-ok'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await ref.read(moderationRepositoryProvider).deleteReview(review.id);
      if (!mounted) return;
      setState(() => _removedIds.add(review.id));
      ref.invalidate(reviewSummaryProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ulasan dihapus.')),
      );
    } on Object catch (e) {
      if (!mounted) return;
      if (e.toString().contains('sudah_dihapus')) {
        setState(() => _removedIds.add(review.id));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus ulasan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(reviewSummaryProvider);
    final listAsync = ref.watch(reviewListProvider);
    final mine = ref.watch(myReviewProvider).value;
    final isDeveloper = ref.watch(isDeveloperProvider);
    final supabaseUrl = ref.watch(supabaseUrlProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummaryCard(summaryAsync, listAsync.value ?? const []),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('tombol-ulasan-tab'),
            onPressed: () => openReviewWithLogin(
              context,
              ref,
              goTo: (path) => context.push(path),
            ),
            icon: const Icon(Icons.rate_review_outlined),
            label: Text(mine == null ? 'Beri Ulasan (+1.000 EXP)' : 'Edit Ulasan'),
          ),
          const SizedBox(height: 16),
          listAsync.when(
            loading: () => const SkeletonList(rows: 3),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Gagal memuat ulasan.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => ref.invalidate(reviewListProvider),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
            data: (raw) {
              final reviews =
                  raw.where((r) => !_removedIds.contains(r.id)).toList();
              final matched = filterReviews(reviews, _filter);
              final shown = visibleReviews(matched, showAll: _showAll);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final star in kReviewFilterChips) ...[
                          _ReviewFilterChip(
                            key: Key('chip-bintang-$star'),
                            selected: _filter == star,
                            label: star == 0
                                ? 'Semua Ulasan (${reviews.length})'
                                : '★ $star Bintang (${countReviewsForStar(reviews, star)})',
                            onTap: () => _pickFilter(star),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (matched.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        _filter == 0
                            ? 'Belum ada ulasan. Jadilah yang pertama.'
                            : 'Belum ada ulasan dengan bintang ini.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else ...[
                    for (final review in shown)
                      _ReviewCard(
                        review: review,
                        avatarUrl: safeAvatarUrl(review.avatarUrl, supabaseUrl),
                        onDelete:
                            isDeveloper ? () => _adminDelete(review) : null,
                      ),
                    if (matched.length > kReviewsPageSize) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('toggle-semua-ulasan'),
                        onPressed: () => setState(() => _showAll = !_showAll),
                        icon: Icon(
                          _showAll
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                        ),
                        label: Text(
                          _showAll
                              ? 'Ringkas Ulasan'
                              : 'Lihat Semua Ulasan (${matched.length})',
                        ),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    AsyncValue<ReviewSummary> summaryAsync,
    List<PublicReview> rawReviews,
  ) {
    final reviews = rawReviews.where((r) => !_removedIds.contains(r.id)).toList();
    final stats = summaryAsync.value;
    final avg = stats?.average;
    final count = stats?.count ?? 0;
    final downloads = stats?.totalDownloads;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.download_rounded,
                    value: downloads == null ? '–' : formatNumberId(downloads),
                    label: 'Total Unduhan',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    icon: Icons.star_rounded,
                    value: avg == null ? '–' : '${avg.toStringAsFixed(1)} / 5',
                    label: 'dari ${formatNumberId(count)} ulasan',
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            for (final star in const [5, 4, 3, 2, 1])
              _StarBar(
                star: star,
                count: countReviewsForStar(reviews, star),
                total: reviews.length,
                selected: _filter == star,
                onTap: () => _pickFilter(star),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.cardRaised,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.accent,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _StarBar extends StatelessWidget {
  const _StarBar({
    required this.star,
    required this.count,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final int star;
  final int count;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = ratingBarRatio(count, total);
    return InkWell(
      key: Key('bar-bintang-$star'),
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.cardRaised : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$star★',
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? AppColors.text : AppColors.textMuted,
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: AppColors.cardRaised,
                  color: AppColors.star,
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(
                '$count',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? AppColors.text : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.avatarUrl,
    required this.onDelete,
  });

  final PublicReview review;
  final String? avatarUrl;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final comment = review.comment;
    final tag = review.verified && review.tagCode.isNotEmpty
        ? review.tagCode
        : null;
    final avatar = UserAvatar(name: review.name, url: avatarUrl);
    final name = Text(
      review.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w700),
    );

    return Card(
      key: Key('ulasan-${review.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tag != null) ProfileLink(tag: tag, child: avatar) else avatar,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (tag != null) ProfileLink(tag: tag, child: name) else name,
                      if (review.verified && review.handleTag.isNotEmpty)
                        Text(
                          review.handleTag,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      if (review.verified && review.level != null) ...[
                        const SizedBox(height: 4),
                        TitleBadge(
                          level: review.level,
                          isDeveloper: review.isDeveloper,
                        ),
                      ],
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    key: Key('admin-hapus-ulasan-${review.id}'),
                    tooltip: 'Hapus ulasan',
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.textMuted),
                    onPressed: onDelete,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var n = 1; n <= 5; n++)
                  Icon(
                    n <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 16,
                    color: n <= review.rating
                        ? AppColors.star
                        : AppColors.textMuted,
                  ),
                const SizedBox(width: 6),
                Text(
                  review.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.star,
                  ),
                ),
              ],
            ),
            if (comment != null && comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '“$comment”',
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            if (review.verified) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.smartphone, size: 14, color: AppColors.textMuted),
                      SizedBox(width: 4),
                      Text(
                        'Akun RisuuMik',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_outlined,
                          size: 14, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text(
                        'Terverifikasi',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewFilterChip extends StatelessWidget {
  const _ReviewFilterChip({
    super.key,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
