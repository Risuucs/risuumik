import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/empty_state.dart';
import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/user_avatar.dart';
import '../auth/providers.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_messages.dart';
import '../level/exp_bar.dart';
import '../level/title_badge.dart';
import '../profile/widgets/account_time_cards.dart';
import '../profile/widgets/stats_cards.dart';
import 'connections.dart';
import 'follow_button.dart';
import 'social.dart';
import 'social_repository.dart';

/// Profil publik `/u/:nomor`.
class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.number});

  final String number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const missing = EmptyState(
      icon: Icons.person_off_outlined,
      message: 'Profil tidak ditemukan',
    );
    final value = tagNumber(number);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Member')),
      body: value == null
          ? missing
          : ref.watch(publicProfileProvider(value)).when(
                // Muat ulang gagal: tetap tampilkan data terakhir.
                skipError: true,
                loading: () => const SkeletonList(),
                error: (error, stack) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Profil gagal dimuat.'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(publicProfileProvider(value)),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
                data: (profile) => profile == null
                    ? missing
                    : _View(profile: profile, number: value),
              ),
    );
  }
}

class _View extends ConsumerWidget {
  const _View({required this.profile, required this.number});

  final PublicProfile profile;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewerId = ref.watch(userIdProvider).value;
    final member = profile.member;
    void refresh() => ref.invalidate(publicProfileProvider(number));

    final Widget action;
    if (viewerId == null) {
      action = TextButton(
        onPressed: () => context.push('/masuk'),
        child: const Text('Masuk untuk mengikuti'),
      );
    } else if (viewerId == member.id) {
      action = TextButton(
        onPressed: () async {
          await context.push('/profil/kelola');
          if (context.mounted) refresh();
        },
        child: const Text('Edit profil'),
      );
    } else {
      action = FollowButton(
          viewerId: viewerId, member: member, onChanged: (_) => refresh());
    }

    // Column, bukan ListView: daftar koneksi tidak boleh dibuang saat digulir.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(
                name: member.username,
                url: safeAvatarUrl(
                    member.avatarUrl, ref.watch(supabaseUrlProvider)),
                size: 72,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.username,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w600)),
                    Text('@${member.handle} ${member.tagCode}',
                        style: const TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    TitleBadge(
                        level: member.level,
                        isDeveloper: member.isDeveloper,
                        large: true),
                  ],
                ),
              ),
            ],
          ),
          Align(alignment: Alignment.centerRight, child: action),
          Text('Lvl. ${member.level}',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.accent)),
          const SizedBox(height: 4),
          ExpBar(exp: profile.exp),
          const SizedBox(height: 16),
          Connections(
            key: ValueKey('${member.id}-$viewerId'),
            profile: profile,
            viewerId: viewerId,
            onChanged: refresh,
          ),
          const SizedBox(height: 16),
          AccountTimeCards(createdAt: profile.createdAt),
          const SizedBox(height: 16),
          StatsRow(
              stats: ref.watch(publicStatsProvider(member.id)).value),
        ],
      ),
    );
  }
}
