import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';

class GuestInvite extends StatelessWidget {
  const GuestInvite({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('ajakan-masuk'),
        leading: const Icon(Icons.forum_outlined, color: AppColors.accent),
        title: const Text('Masuk untuk ikut Global Chat'),
        subtitle: const Text('Ngobrol dengan sesama pembaca.',
            style: TextStyle(color: AppColors.textMuted)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/masuk'),
      ),
    );
  }
}
