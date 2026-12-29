import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../auth/providers.dart';
import '../../profile/profile.dart';
import '../../profile/widgets/profile_avatar.dart';

/// Avatar, username, level, dan bilah EXP. Gagal memuat hanya mengganti
/// bagian ini.
class AccountHeader extends ConsumerWidget {
  const AccountHeader({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(userId));
    return profile.when(
      skipError: true,
      loading: () => const Skeleton(
        width: double.infinity,
        height: 64,
        radius: 16,
      ),
      error: (error, stack) => Row(
        children: [
          const Expanded(child: Text('Gagal memuat profil.')),
          TextButton(
            onPressed: () => ref.invalidate(profileProvider(userId)),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
      data: (p) => _Content(profile: p),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProfileAvatar(profile: profile, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(profile.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Text('Lvl. ${profile.level}',
                      style: const TextStyle(color: AppColors.accent)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: profile.expInLevel / kExpPerLevel,
                  minHeight: 8,
                  backgroundColor: AppColors.cardRaised,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text('${profile.expInLevel} / $kExpPerLevel',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }
}
