import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui/user_avatar.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_messages.dart';
import '../level/title_badge.dart';
import 'follow_button.dart';
import 'social.dart';

/// Satu member di hasil cari dan daftar koneksi.
class MemberTile extends ConsumerWidget {
  const MemberTile({
    super.key,
    required this.member,
    required this.viewerId,
    this.onChanged,
    this.onReturn,
  });

  final Member member;
  final String? viewerId;
  final ValueChanged<bool>? onChanged;

  /// Dipanggil setelah kembali dari profil: relasi bisa sudah berubah.
  final VoidCallback? onReturn;

  Future<void> _open(BuildContext context) async {
    final href = profileHref(member.tagCode);
    if (href == null) return;
    await context.push(href);
    onReturn?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewer = viewerId;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                key: Key('member-${member.id}'),
                borderRadius: BorderRadius.circular(kControlRadius),
                onTap: () => _open(context),
                child: Row(
                  children: [
                    UserAvatar(
                      name: member.username,
                      url: safeAvatarUrl(
                          member.avatarUrl, ref.watch(supabaseUrlProvider)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.username,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          TitleBadge(
                              level: member.level,
                              isDeveloper: member.isDeveloper),
                          Text('@${member.handle} ${member.tagCode}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (viewer != null && viewer != member.id) ...[
              const SizedBox(width: 8),
              FollowButton(
                  viewerId: viewer, member: member, onChanged: onChanged),
            ],
          ],
        ),
      ),
    );
  }
}
