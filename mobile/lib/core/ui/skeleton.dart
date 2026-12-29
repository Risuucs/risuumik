import 'package:flutter/material.dart';

import '../theme.dart';

/// Kotak pemuatan berkilau, padanan kelas `.skeleton` di web. Diam bila
/// animasi dimatikan lewat pengaturan sistem.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _shimmer,
          builder: (context, _) {
            // Kilau bergerak dari luar kiri ke luar kanan.
            final x = _shimmer.value * 4 - 2;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(x - 1, 0),
                  end: Alignment(x + 1, 0),
                  colors: const [
                    AppColors.cardRaised,
                    Color(0xFF1D3044),
                    AppColors.cardRaised,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Kerangka daftar: kotak sampul dan dua baris teks.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat',
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: rows,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const Row(
          children: [
            Skeleton(width: 40, height: 56),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: double.infinity, height: 14),
                  SizedBox(height: 8),
                  Skeleton(width: 120, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka grid sampul komik.
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({super.key, this.columns = 3, this.count = 9});

  final int columns;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat',
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.66,
        ),
        itemCount: count,
        itemBuilder: (_, _) => const Skeleton(height: double.infinity, radius: 14),
      ),
    );
  }
}
