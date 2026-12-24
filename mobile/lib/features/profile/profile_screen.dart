import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/providers.dart';
import 'profile.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: userId.when(
        data: (id) => id == null ? const _Guest() : _LoggedIn(userId: id),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const _Guest(),
      ),
    );
  }
}

class _Guest extends StatelessWidget {
  const _Guest();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.account_circle_outlined,
                size: 72, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text(
              'Kamu membaca sebagai tamu. Akun menyimpan progres dan '
              'membuka fitur komunitas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.push('/masuk'),
              child: const Text('Masuk'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => context.push('/daftar'),
              child: const Text('Daftar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoggedIn extends ConsumerWidget {
  const _LoggedIn({required this.userId});

  final String userId;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.signOut();
    } catch (_) {
      // Sesi masih ada: beri tahu user. Bila sesi sudah hilang, abaikan.
      if (context.mounted && repo.currentUserId != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Gagal keluar. Coba lagi.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(userId));
    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat profil.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.invalidate(profileProvider(userId)),
              child: const Text('Coba lagi'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _signOut(context, ref),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
      data: (p) => _ProfileCard(
        profile: p,
        onSignOut: () => _signOut(context, ref),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile, required this.onSignOut});

  final Profile profile;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.primary,
            child: Text(profile.initial,
                style: const TextStyle(fontSize: 36, color: AppColors.text)),
          ),
          const SizedBox(height: 16),
          Text(profile.username,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(profile.tagCode,
              style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Text('Level ${profile.level}',
              style: const TextStyle(color: AppColors.accent)),
          const SizedBox(height: 24),
          OutlinedButton(onPressed: onSignOut, child: const Text('Keluar')),
        ],
      ),
    );
  }
}
