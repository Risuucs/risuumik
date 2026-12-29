import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../level/level.dart';
import '../../level/title_badge.dart';
import '../../level/title_panel.dart';
import '../profile.dart';
import 'profile_avatar.dart';

class ProfileHeader extends StatefulWidget {
  const ProfileHeader({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final progress = levelProgress(profile.exp);
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatar(profile: profile),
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
                  Text(profile.handleTag,
                      style: const TextStyle(color: AppColors.textMuted)),
                  Semantics(
                    button: true,
                    expanded: _open,
                    hint: 'Lihat daftar gelar',
                    child: InkWell(
                      key: const Key('buka-gelar'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _open = !_open),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 40),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: TitleBadge(
                                  level: profile.level,
                                  isDeveloper: profile.isDeveloper,
                                  large: true),
                            ),
                            Icon(
                                _open ? Icons.expand_less : Icons.expand_more,
                                color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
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
        AnimatedSize(
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TitlePanel(
                      exp: profile.exp, isDeveloper: profile.isDeveloper),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 16),
        Text(
            progress.max
                ? 'EXP MAX'
                : 'EXP ${progress.current} / $kExpPerLevel',
            style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.ratio,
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
