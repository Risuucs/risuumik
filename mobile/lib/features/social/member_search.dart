import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import 'member_tile.dart';
import 'social.dart';
import 'social_repository.dart';

/// Tab Cari Member.
class MemberSearch extends ConsumerStatefulWidget {
  const MemberSearch({super.key, required this.viewerId});

  final String? viewerId;

  @override
  ConsumerState<MemberSearch> createState() => _MemberSearchState();
}

class _MemberSearchState extends ConsumerState<MemberSearch>
    with AutomaticKeepAliveClientMixin {
  Timer? _timer;
  var _term = '';

  /// null selama belum ada balasan.
  List<Member>? _found;
  var _failed = false;

  /// Nomor permintaan terakhir; balasan yang lebih lama diabaikan.
  var _turn = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _changed(String value) {
    final term = value.trim();
    if (term == _term) return;
    _timer?.cancel();
    _turn++;
    setState(() {
      _term = term;
      _found = null;
      _failed = false;
    });
    if (term.isNotEmpty) {
      _timer = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  Future<void> _search() async {
    if (!mounted || _term.isEmpty) return;
    final turn = ++_turn;
    try {
      final found =
          await ref.read(socialRepositoryProvider).search(_term);
      if (!mounted || turn != _turn) return;
      setState(() {
        _found = found;
        _failed = false;
      });
    } on Object {
      if (!mounted || turn != _turn) return;
      setState(() => _failed = true);
    }
  }

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted)),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final found = _found;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const Key('cari-member'),
          maxLength: 50,
          autocorrect: false,
          onChanged: _changed,
          decoration: const InputDecoration(
            hintText: 'Cari nama, @username, atau #nomor',
            prefixIcon: Icon(Icons.search),
            counterText: '',
          ),
        ),
        const SizedBox(height: 8),
        if (_term.isEmpty)
          _note('Ketik nama, @username, atau #nomor.')
        else if (_failed)
          _note('Pencarian gagal. Periksa koneksi.')
        else if (found == null)
          _note('Mencari...')
        else if (found.isEmpty)
          _note('Member tidak ditemukan.')
        else ...[
          for (final (i, member) in found.indexed)
            MemberTile(
              key: ValueKey(member.id),
              member: member,
              viewerId: widget.viewerId,
              onChanged: (value) =>
                  setState(() => found[i] = member.withFollow(value)),
              onReturn: _search,
            ),
          if (found.length == kSearchLimit)
            _note('Hanya $kSearchLimit hasil pertama. Persempit pencarian.'),
        ],
      ],
    );
  }
}
