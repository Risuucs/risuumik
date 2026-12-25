import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/providers.dart';
import '../auth/sign_out.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(userIdProvider).value != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            key: const Key('sumber'),
            leading: const Icon(Icons.extension_outlined),
            title: const Text('Sumber Komik'),
            onTap: () => context.push('/pengaturan/sumber'),
          ),
          if (loggedIn) ...[
            ListTile(
              key: const Key('lapor-kendala'),
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Lapor Kendala'),
              onTap: () => context.push('/pengaturan/lapor'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () => signOutAndReturn(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}
