import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../../sources/models.dart';
import '../../../sources/ui/cover_image.dart';
import '../../comic/providers.dart';

const _kCarouselHeight = 268.0;
const _kAutoSlideInterval = Duration(seconds: 5);

class SpotlightCarousel extends ConsumerWidget {
  const SpotlightCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: ref.watch(homeSpotlightProvider).when<Widget>(
            loading: () => const Padding(
              key: ValueKey('spotlight-skeleton'),
              padding: EdgeInsets.only(top: 24),
              child: _SpotlightSkeleton(),
            ),
            error: (error, _) => Padding(
              key: const ValueKey('spotlight-error'),
              padding: const EdgeInsets.only(top: 24, bottom: 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Gagal memuat sorotan komik.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(homeSpotlightProvider),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
            data: (result) {
              if (result.items.isEmpty) {
                return const SizedBox.shrink(key: ValueKey('spotlight-empty'));
              }
              return Padding(
                key: const ValueKey('spotlight-data'),
                padding: const EdgeInsets.only(top: 24),
                child: _SpotlightCoverflow(
                  items: result.items,
                  usedFallback: result.usedFallback,
                ),
              );
            },
          ),
    );
  }
}

class _SpotlightSkeleton extends StatelessWidget {
  const _SpotlightSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat sorotan',
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 92, height: 18, radius: 6),
          SizedBox(height: 12),
          SizedBox(
            height: _kCarouselHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  flex: 2,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 6),
                    child: Skeleton(
                      width: double.infinity,
                      height: double.infinity,
                      radius: 16,
                    ),
                  ),
                ),
                Flexible(
                  flex: 5,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Skeleton(
                      width: double.infinity,
                      height: double.infinity,
                      radius: 16,
                    ),
                  ),
                ),
                Flexible(
                  flex: 2,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 6),
                    child: Skeleton(
                      width: double.infinity,
                      height: double.infinity,
                      radius: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightCoverflow extends StatefulWidget {
  const _SpotlightCoverflow({
    required this.items,
    required this.usedFallback,
  });

  final List<ComicSummary> items;
  final bool usedFallback;

  @override
  State<_SpotlightCoverflow> createState() => _SpotlightCoverflowState();
}

class _SpotlightCoverflowState extends State<_SpotlightCoverflow> {
  late final PageController _controller;
  Timer? _autoSlide;
  late int _currentIndex;
  bool _userDragging = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.items.length >= 3 ? 1 : 0;
    _controller = PageController(
      viewportFraction: 0.62,
      initialPage: _currentIndex,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAutoSlide();
  }

  @override
  void didUpdateWidget(covariant _SpotlightCoverflow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.length != oldWidget.items.length) {
      if (_currentIndex >= widget.items.length) {
        _currentIndex = 0;
      }
      _syncAutoSlide();
    }
  }

  void _syncAutoSlide() {
    _autoSlide?.cancel();
    _autoSlide = null;
    if (widget.items.length <= 1 || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _autoSlide = Timer.periodic(_kAutoSlideInterval, (_) {
      if (!mounted || _userDragging || !_controller.hasClients) return;
      final next = (_currentIndex + 1) % widget.items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlide?.cancel();
    _controller.dispose();
    super.dispose();
  }

  String _formatSourceLabel(String sourceId) {
    if (sourceId.isEmpty) return '';
    return '${sourceId[0].toUpperCase()}${sourceId.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Sorotan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (widget.usedFallback) ...[
              const SizedBox(width: 8),
              const Text(
                'MangaDex (darurat)',
                style: TextStyle(fontSize: 11, color: AppColors.textDim),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _kCarouselHeight,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification &&
                  notification.dragDetails != null) {
                _userDragging = true;
              } else if (notification is ScrollEndNotification) {
                _userDragging = false;
              }
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.items.length,
              onPageChanged: (index) {
                if (_currentIndex != index) {
                  setState(() => _currentIndex = index);
                }
              },
              itemBuilder: (context, index) {
                final comic = widget.items[index];
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final page = _controller.hasClients
                        ? (_controller.page ??
                            _controller.initialPage.toDouble())
                        : _controller.initialPage.toDouble();
                    final distance = (page - index).abs().clamp(0.0, 1.0);
                    final scale = 1.0 - (distance * 0.16);
                    final opacity = 1.0 - (distance * 0.35);
                    final isFocused = distance < 0.3;

                    return Center(
                      child: Opacity(
                        opacity: opacity,
                        child: Transform.scale(
                          scale: scale,
                          child: _SpotlightCard(
                            comic: comic,
                            sourceLabel: _formatSourceLabel(comic.sourceId),
                            focused: isFocused,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        if (widget.items.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.items.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: i == _currentIndex ? 18 : 6,
                  decoration: BoxDecoration(
                    color: i == _currentIndex
                        ? AppColors.accent
                        : AppColors.textDim.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({
    required this.comic,
    required this.sourceLabel,
    required this.focused,
  });

  final ComicSummary comic;
  final String sourceLabel;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final cover = comic.cover;
    final latest = comic.latestChapter;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: focused
              ? AppColors.accent.withValues(alpha: 0.55)
              : AppColors.border,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Material(
          color: AppColors.card,
          child: InkWell(
            onTap: () => context.push(comicPath(comic)),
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
                        size: 40,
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
                        Color(0x33000000),
                        Color(0x00000000),
                        Color(0xDD0B0F17),
                      ],
                      stops: [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (sourceLabel.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            sourceLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      if (latest != null && latest.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            latest,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Text(
                    comic.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
