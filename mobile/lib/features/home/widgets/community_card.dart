import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';

/// Pintu masuk `/komunitas`, juga untuk tamu.
class CommunityCard extends StatelessWidget {
  const CommunityCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('kartu-komunitas'),
        leading: const Icon(Icons.groups_outlined, color: AppColors.accent),
        title: const Text('Komunitas'),
        subtitle: const Text('Ulasan, obrolan & cari member'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/komunitas'),
      ),
    );
  }
}
