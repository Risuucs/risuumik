import 'package:flutter/material.dart';

import '../../../core/app_version.dart';
import '../../../core/theme.dart';
import '../../../sources/adapters/configurable_html_adapter.dart';
import '../../../sources/source_adapter.dart';
import '../../../sources/ui/source_image.dart';
import '../explore_controller.dart';

const _badgeColors = [
  Color(0xFF7C3AED),
  Color(0xFFDC2626),
  Color(0xFF0369A1),
  Color(0xFF047857),
  Color(0xFFB45309),
  Color(0xFFBE185D),
];

/// Warna tetap per sumber.
Color sourceColor(String id) =>
    _badgeColors[id.codeUnits.fold<int>(0, (a, b) => a + b) %
        _badgeColors.length];

Map<String, String> _coverHeaders(ComicSourceAdapter source) =>
    source is ConfigurableHtmlAdapter
        ? source.imageHeaders
        : const {'User-Agent': 'RisuuMik/$kAppVersion'};

class ExploreComicCard extends StatelessWidget {
  const ExploreComicCard({super.key, required this.item, required this.onTap});

  final ExploreItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cover = item.comic.cover;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.card),
          if (cover != null)
            SourceImage(url: cover, headers: _coverHeaders(item.source))
          else
            const Icon(Icons.menu_book_rounded, color: AppColors.textMuted),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
          ),
          Positioned(
            top: 6,
            left: 6,
            right: 6,
            child: Align(
              alignment: Alignment.topLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: sourceColor(item.source.id),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.source.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Text(
              item.comic.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    );
  }
}
