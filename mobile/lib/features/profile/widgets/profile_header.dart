import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../profile.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Avatar(profile: profile),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(profile.tagCode,
                      style: const TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _Chip(
                          child: Text('Lvl. ${profile.level}',
                              style: const TextStyle(color: AppColors.accent))),
                      _Chip(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_fire_department,
                                size: 16, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text('${profile.streakDays} hari'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('EXP ${profile.expInLevel} / $kExpPerLevel',
            style: const TextStyle(color: AppColors.textMuted)),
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
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton(
            key: const Key('kelola-profil'),
            onPressed: () => context.push('/profil/kelola'),
            child: const Text('Kelola Profil'),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final initial = Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(profile.initial,
          style: const TextStyle(fontSize: 32, color: AppColors.text)),
    );
    final url = profile.avatarUrl;
    return SizedBox(
      width: 80,
      height: 80,
      child: ClipOval(
        child: url == null
            ? initial
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
