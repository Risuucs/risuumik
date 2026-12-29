import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/user_avatar.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_messages.dart';
import '../level/title_badge.dart';
import '../moderation/ban_rules.dart';
import '../moderation/moderation_providers.dart';
import '../moderation/moderation_repository.dart';
import 'admin_dialogs.dart';
import 'admin_rules.dart';

class AdminUsersTab extends ConsumerStatefulWidget {
  const AdminUsersTab({super.key, required this.bannedOnly});

  final bool bannedOnly;

  @override
  ConsumerState<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<AdminUsersTab> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<AdminUser>? _users;
  bool _failed = false;
  String? _message;
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _reload);
  }

  Future<void> _reload() async {
    final turn = ++_turn;
    try {
      final rows = await ref.read(moderationRepositoryProvider).searchUsers(
            query: _query.text.trim(),
            limit: kAdminUserLimit,
            bannedOnly: widget.bannedOnly,
          );
      if (!mounted || turn != _turn) return;
      setState(() {
        _users = rows;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || turn != _turn) return;
      setState(() => _failed = true);
    }
  }

  void _done(String message) {
    setState(() => _message = message);
    _reload();
  }

  Future<void> _unban(AdminUser user) async {
    final ok = await showAdminConfirm(
      context,
      title: 'Buka blokir ${user.username}?',
      confirmLabel: 'Buka Blokir',
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(moderationRepositoryProvider).unbanUser(targetId: user.id);
      if (!mounted) return;
      _done('Blokir ${user.username} dibuka.');
    } catch (_) {
      if (!mounted) return;
      _done('Gagal membuka blokir ${user.username}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _users;
    final message = _message;
    final supabaseUrl = ref.watch(supabaseUrlProvider);
    final repo = ref.read(moderationRepositoryProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            key: const Key('admin-search'),
            controller: _query,
            maxLength: 40,
            onChanged: _onQueryChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama atau #nomor',
              prefixIcon: Icon(Icons.search),
              counterText: '',
            ),
          ),
        ),
        if (message != null && message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message,
                key: const Key('admin-status'),
                style: const TextStyle(fontSize: 13, color: AppColors.accent),
              ),
            ),
          ),
        Expanded(
          child: _failed
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Daftar pengguna gagal dimuat.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                )
              : users == null
                  ? const SkeletonList()
                  : users.isEmpty
                      ? Center(
                          child: Text(
                            widget.bannedOnly && _query.text.trim().isEmpty
                                ? 'Tidak ada pengguna yang diblokir.'
                                : 'Pengguna tidak ditemukan.',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _reload,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: users.length +
                                (users.length == kAdminUserLimit ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == users.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text(
                                    'Hanya $kAdminUserLimit hasil pertama. Persempit pencarian.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDim,
                                    ),
                                  ),
                                );
                              }
                              final u = users[index];
                              return _AdminUserCard(
                                user: u,
                                avatarUrl:
                                    safeAvatarUrl(u.avatarUrl, supabaseUrl),
                                onExp: () async {
                                  final result = await showExpDialog(
                                    context,
                                    user: u,
                                    repo: repo,
                                  );
                                  if (result != null && mounted) _done(result);
                                },
                                onBan: () async {
                                  final result = await showBanDialog(
                                    context,
                                    user: u,
                                    repo: repo,
                                  );
                                  if (result != null && mounted) _done(result);
                                },
                                onUnban: () => _unban(u),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  const _AdminUserCard({
    required this.user,
    required this.avatarUrl,
    required this.onExp,
    required this.onBan,
    required this.onUnban,
  });

  final AdminUser user;
  final String? avatarUrl;
  final VoidCallback onExp;
  final VoidCallback onBan;
  final VoidCallback onUnban;

  @override
  Widget build(BuildContext context) {
    final bannedUntil = user.bannedUntil;
    final banReason = user.banReason;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(name: user.username, url: avatarUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            user.username,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TitleBadge(
                            level: user.level,
                            isDeveloper: user.isDeveloper,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${user.handleTag} · Level ${user.level} · '
                        '${formatNumberId(user.exp)} EXP',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (user.isBanned) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Diblokir '
                          '${bannedUntil != null ? 'sampai ${formatWibDateTime(bannedUntil)}' : 'permanen'}'
                          '${banReason != null && banReason.isNotEmpty ? ' · $banReason' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.star,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  key: Key('atur-exp-${user.id}'),
                  onPressed: onExp,
                  child: const Text('Atur EXP'),
                ),
                if (user.isBanned)
                  OutlinedButton(
                    key: Key('buka-blokir-${user.id}'),
                    onPressed: onUnban,
                    child: const Text('Buka Blokir'),
                  ),
                if (!user.isDeveloper)
                  OutlinedButton(
                    key: Key('blokir-${user.id}'),
                    onPressed: onBan,
                    child: Text(user.isBanned ? 'Ubah Blokir' : 'Blokir'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
