import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../auth/auth_messages.dart';
import 'social.dart';
import 'social_repository.dart';

/// Hanya untuk yang sudah masuk, dan tidak untuk diri sendiri.
class FollowButton extends ConsumerStatefulWidget {
  const FollowButton({
    super.key,
    required this.viewerId,
    required this.member,
    this.onChanged,
  });

  final String viewerId;
  final Member member;

  /// Dipanggil setelah server menerima; nilainya status mengikuti yang baru.
  final ValueChanged<bool>? onChanged;

  @override
  ConsumerState<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<FollowButton> {
  late var _following = widget.member.iFollow;
  var _busy = false;

  @override
  void didUpdateWidget(FollowButton old) {
    super.didUpdateWidget(old);
    if (old.member.iFollow != widget.member.iFollow ||
        old.member.id != widget.member.id) {
      _following = widget.member.iFollow;
    }
  }

  Future<bool> _confirmUnfriend() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${widget.member.username} dari teman?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('hapus-teman'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return yes == true;
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_following && widget.member.followsMe && !await _confirmUnfriend()) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final next = !_following;
    final repository = ref.read(socialRepositoryProvider);
    String? error;
    try {
      final action = next ? repository.follow : repository.unfollow;
      await action(widget.viewerId, widget.member.id)
          .timeout(kRequestTimeout);
    } on PostgrestException catch (e) {
      error = followError(e.code, e.message);
    } on Object {
      error = 'Gagal. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) _following = next;
    });
    if (error == null) {
      widget.onChanged?.call(next);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = followState(_following, widget.member.followsMe);
    final key = Key('ikuti-${widget.member.id}');
    final onPressed = _busy ? null : _toggle;
    return state.primary
        ? FilledButton(
            key: key, onPressed: onPressed, child: Text(state.label))
        : OutlinedButton(
            key: key, onPressed: onPressed, child: Text(state.label));
  }
}
