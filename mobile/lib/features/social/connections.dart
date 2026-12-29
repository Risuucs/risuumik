import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import 'member_tile.dart';
import 'social.dart';
import 'social_repository.dart';

/// Tiga angka sosial dan daftarnya.
class Connections extends ConsumerStatefulWidget {
  const Connections({
    super.key,
    required this.profile,
    required this.viewerId,
    required this.onChanged,
  });

  final PublicProfile profile;
  final String? viewerId;

  /// Relasi berubah: angka perlu dimuat ulang.
  final VoidCallback onChanged;

  @override
  ConsumerState<Connections> createState() => _ConnectionsState();
}

class _ConnectionsState extends ConsumerState<Connections> {
  ConnectionKind? _open;
  List<Member>? _members;
  var _more = false;
  var _failed = false;
  var _turn = 0;

  int _count(PublicProfile p, ConnectionKind kind) => switch (kind) {
        ConnectionKind.followers => p.followers,
        ConnectionKind.following => p.following,
        ConnectionKind.friends => p.friends,
      };

  @override
  void didUpdateWidget(Connections old) {
    super.didUpdateWidget(old);
    final open = _open;
    if (open != null &&
        _count(old.profile, open) != _count(widget.profile, open)) {
      _load(const []);
    }
  }

  Future<void> _load(List<Member> from) async {
    final kind = _open;
    if (kind == null) return;
    final turn = ++_turn;
    try {
      final rows = await ref
          .read(socialRepositoryProvider)
          .connections(widget.profile.member.id, kind, from.length);
      if (!mounted || turn != _turn) return;
      final seen = {for (final m in from) m.id};
      setState(() {
        _members = [...from, ...rows.where((m) => !seen.contains(m.id))];
        _more = rows.length == kConnectionPage;
        _failed = false;
      });
    } on Object {
      if (!mounted || turn != _turn) return;
      setState(() => _failed = true);
    }
  }

  void _toggle(ConnectionKind kind) {
    _turn++;
    setState(() {
      _open = _open == kind ? null : kind;
      _members = null;
      _more = false;
      _failed = false;
    });
    _load(const []);
  }

  @override
  Widget build(BuildContext context) {
    final members = _members;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (kind, label) in const [
              (ConnectionKind.followers, 'Pengikut'),
              (ConnectionKind.following, 'Mengikuti'),
              (ConnectionKind.friends, 'Teman'),
            ])
              Expanded(
                child: Card(
                  color: _open == kind ? AppColors.cardRaised : null,
                  child: InkWell(
                    key: Key('koneksi-${kind.name}'),
                    borderRadius: BorderRadius.circular(kCardRadius),
                    onTap: () => _toggle(kind),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          Text('${_count(widget.profile, kind)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent)),
                          Text(label,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_open != null) ...[
          const SizedBox(height: 8),
          if (_failed) ...[
            const Text('Daftar gagal dimuat.', textAlign: TextAlign.center),
            TextButton(
              onPressed: () => _load(members ?? const []),
              child: const Text('Coba lagi'),
            ),
          ] else if (members == null)
            const Text('Memuat daftar...', textAlign: TextAlign.center)
          else if (members.isEmpty)
            const Text('Belum ada.', textAlign: TextAlign.center)
          else
            for (final (i, member) in members.indexed)
              MemberTile(
                key: ValueKey(member.id),
                member: member,
                viewerId: widget.viewerId,
                onChanged: (value) {
                  setState(() => members[i] = member.withFollow(value));
                  widget.onChanged();
                },
                onReturn: widget.onChanged,
              ),
          if (_more && members != null && !_failed)
            OutlinedButton(
              key: const Key('muat-lagi'),
              onPressed: () => _load(members),
              child: const Text('Muat lagi'),
            ),
        ],
      ],
    );
  }
}
