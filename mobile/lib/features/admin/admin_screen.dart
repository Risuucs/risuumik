import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../auth/providers.dart';
import 'admin_logs_tab.dart';
import 'admin_users_tab.dart';

/// Panel Admin & Moderasi khusus Developer.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userIdAsync = ref.watch(userIdProvider);
    final userId = userIdAsync.value;
    if (userIdAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panel Admin')),
        body: const SkeletonList(),
      );
    }
    if (userId == null) return const _AccessDenied();

    final profileAsync = ref.watch(profileProvider(userId));
    return profileAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Panel Admin')),
        body: const SkeletonList(),
      ),
      error: (_, _) => const _AccessDenied(),
      data: (profile) {
        if (!profile.isDeveloper) return const _AccessDenied();
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Panel Admin'),
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Pengguna & EXP'),
                  Tab(text: 'Diblokir'),
                  Tab(text: 'Log Moderasi'),
                ],
              ),
            ),
            body: const TabBarView(
              children: [
                AdminUsersTab(bannedOnly: false),
                AdminUsersTab(bannedOnly: true),
                AdminLogsTab(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel Admin')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: AppColors.textMuted),
              const SizedBox(height: 12),
              const Text(
                'Akses ditolak. Halaman ini khusus Developer.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/profil'),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
