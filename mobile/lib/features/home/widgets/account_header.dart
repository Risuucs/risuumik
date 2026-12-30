import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../auth/providers.dart';
import '../../level/level.dart';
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
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: profile.when(
        skipError: true,
        loading: () => const Skeleton(
          key: ValueKey('account-header-skeleton'),
          width: double.infinity,
          height: 68,
          radius: 16,
        ),
        error: (error, stack) => Row(
          key: const ValueKey('account-header-error'),
          children: [
            const Expanded(child: Text('Gagal memuat profil.')),
            TextButton(
              onPressed: () => ref.invalidate(profileProvider(userId)),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
        data: (p) => _Content(key: ValueKey('account-${p.tagCode}'), profile: p),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final progress = levelProgress(profile.exp);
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
                      style: const TextStyle(
                          color: AppColors.accent, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress.ratio,
                  minHeight: 10,
                  backgroundColor: AppColors.cardRaised,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                  progress.max
                      ? 'EXP MAX'
                      : '${progress.current} / $kExpPerLevel',
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
