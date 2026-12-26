import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../sources/models.dart';

/// Pil melayang `KOMIK` | `NOVEL`.
class ContentToggle extends StatelessWidget {
  const ContentToggle({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ContentType selected;
  final ValueChanged<ContentType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardRaised,
      elevation: 6,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _option(ContentType.comic, Icons.menu_book_rounded, 'KOMIK'),
            _option(ContentType.novel, Icons.article_outlined, 'NOVEL'),
          ],
        ),
      ),
    );
  }

  Widget _option(ContentType type, IconData icon, String label) {
    final active = type == selected;
    final color = active ? AppColors.text : AppColors.textMuted;
    return Material(
      color: active ? AppColors.primary : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onSelected(type),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
