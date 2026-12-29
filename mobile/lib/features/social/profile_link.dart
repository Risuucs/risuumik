import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'social.dart';

/// Ketuk untuk membuka profil publik; tanpa nomor sah, [child] apa adanya.
class ProfileLink extends StatelessWidget {
  const ProfileLink({super.key, required this.tag, required this.child});

  final String? tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final href = profileHref(tag);
    if (href == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(href),
      child: child,
    );
  }
}
