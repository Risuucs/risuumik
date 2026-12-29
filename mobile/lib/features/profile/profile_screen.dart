import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../auth/providers.dart';
import '../auth/sign_out.dart';
import '../moderation/ban_widgets.dart';
import '../social/social.dart';
import 'profile.dart';
import 'widgets/account_time_cards.dart';
import 'widgets/pet_summary_card.dart';
import 'widgets/profile_header.dart';
import 'widgets/stats_cards.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            key: const Key('pengaturan'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/pengaturan'),
          ),
        ],
      ),
      body: userId.when(
        data: (id) => id == null ? const _Guest() : _LoggedIn(userId: id),
        loading: () => const SkeletonList(),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(userId));
    return profile.when(
      // Muat ulang gagal: tetap tampilkan data terakhir.
      skipError: true,
      loading: () => const SkeletonList(),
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
              onPressed: () => signOutAndReturn(context, ref),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
      data: (p) => _ProfileView(profile: p, userId: userId),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView({required this.profile, required this.userId});

  final Profile profile;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final href = profileHref(profile.tagCode);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BanNoticeCard(userId: userId),
          ProfileHeader(profile: profile),
          if (href != null)
            TextButton.icon(
              key: const Key('profil-publik'),
              onPressed: () => context.push(href),
              icon: const Icon(Icons.people_outline),
              label: const Text('Profil publik, pengikut & teman'),
            ),
          if (profile.isDeveloper)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: OutlinedButton.icon(
                key: const Key('panel-admin'),
                onPressed: () => context.push('/admin'),
                icon: const Icon(Icons.admin_panel_settings_outlined),
                label: const Text('Panel Admin'),
              ),
            ),
          const SizedBox(height: 16),
          AccountTimeCards(createdAt: profile.createdAt),
          const SizedBox(height: 20),
          StatsCards(userId: userId),
          const SizedBox(height: 20),
          PetSummaryCard(profile: profile),
        ],
      ),
    );
  }
}
