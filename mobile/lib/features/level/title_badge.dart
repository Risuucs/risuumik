import 'package:flutter/material.dart';

import 'level.dart';

/// Badge gelar; padanan `TitleBadge` di web.
class TitleBadge extends StatelessWidget {
  const TitleBadge({
    super.key,
    required this.level,
    this.isDeveloper = false,
    this.large = false,
  });

  final int? level;
  final bool? isDeveloper;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final badge = badgeFor(level, isDeveloper: isDeveloper);
    final colors = badge.background;
    return Semantics(
      label: 'Gelar ${badge.title}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: large ? 8 : 6, vertical: large ? 3 : 1),
        decoration: BoxDecoration(
          color: colors.length == 1 ? colors.first : null,
          gradient: colors.length == 1
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: badge.border),
          boxShadow: badge.glow
              ? const [BoxShadow(color: Color(0x73FACC15), blurRadius: 8)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(badge.icon, size: large ? 13 : 11, color: Colors.white),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                badge.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: large ? 11 : 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
