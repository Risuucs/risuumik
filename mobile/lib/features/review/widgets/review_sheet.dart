import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../auth/providers.dart';
import '../../moderation/ban_widgets.dart';
import '../../moderation/moderation_providers.dart';
import '../review_providers.dart';
import '../review_repository.dart';
import 'star_row.dart';

/// Hasil penutupan form ulasan. `null` berarti dibatalkan.
typedef ReviewSheetResult = ({bool deleted, bool awarded});

/// Membuka form ulasan, memperbarui cache & profil bila mendapat bonus +1.000 EXP.
Future<void> openReviewSheetFlow(
  BuildContext context,
  WidgetRef ref, {
  int? rating,
}) async {
  final userId = ref.read(userIdProvider).value;
  if (userId == null) {
    final path = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Butuh akun'),
        content: const Text(
          'Rating terverifikasi butuh akun. Masuk atau daftar dulu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, '/daftar'),
            child: const Text('Daftar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, '/masuk'),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
    if (path != null && context.mounted) {
      // Gunakan Navigator/GoRouter dari pemanggil lewat callback di bawah bila perlu.
      throw _LoginRedirect(path);
    }
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  final MyReview? mine;
  try {
    mine = await ref.read(myReviewProvider.future);
  } on Object {
    ref.invalidate(myReviewProvider);
    messenger.showSnackBar(
      const SnackBar(content: Text('Gagal memuat ulasanmu. Coba lagi.')),
    );
    return;
  }
  if (!context.mounted) return;
  final result = await showModalBottomSheet<ReviewSheetResult>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (sheet) => ReviewSheet(
      rating: rating ?? mine?.rating ?? 0,
      existing: mine,
    ),
  );
  if (result == null || !context.mounted) return;
  ref.invalidate(myReviewProvider);
  ref.invalidate(reviewSummaryProvider);
  ref.invalidate(reviewListProvider);
  if (result.awarded) {
    ref.invalidate(profileProvider(userId));
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Ulasan tersimpan! Kamu mendapat +1.000 EXP.'),
      ),
    );
  } else if (result.deleted) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Ulasan dihapus.')),
    );
  } else {
    messenger.showSnackBar(
      const SnackBar(content: Text('Ulasan tersimpan. Terima kasih!')),
    );
  }
}

class _LoginRedirect implements Exception {
  const _LoginRedirect(this.path);
  final String path;
}

/// Versi aman dengan callback navigasi login (menghindari import go_router circular).
Future<void> openReviewWithLogin(
  BuildContext context,
  WidgetRef ref, {
  int? rating,
  required Future<void> Function(String path) goTo,
}) async {
  try {
    await openReviewSheetFlow(context, ref, rating: rating);
  } on _LoginRedirect catch (redirect) {
    if (context.mounted) await goTo(redirect.path);
  }
}

/// Form ulasan. Ditutup dengan [ReviewSheetResult] bila tersimpan atau dihapus.
class ReviewSheet extends ConsumerStatefulWidget {
  const ReviewSheet({super.key, required this.rating, this.existing});

  final int rating;
  final MyReview? existing;

  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  late var _rating = widget.rating;
  late final _comment =
      TextEditingController(text: widget.existing?.comment ?? '');
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final awarded = await ref
          .read(reviewRepositoryProvider)
          .submit(_rating, _comment.text.trim());
      if (mounted) {
        Navigator.pop<ReviewSheetResult>(
          context,
          (deleted: false, awarded: awarded),
        );
      }
    } on Object catch (e) {
      if (!mounted) return;
      final userId = ref.read(userIdProvider).value;
      if (userId != null &&
          await handleBannedError(context, ref, userId, e)) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString().contains('ulasan_terlalu_sering')
            ? 'Terlalu sering mengubah ulasan. Coba lagi nanti.'
            : 'Ulasan gagal dikirim. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus ulasanmu?'),
        content: const Text(
          'Ulasan akan dihapus dari daftar publik. Bonus EXP tidak bisa diambil ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('konfirmasi-hapus-ulasan'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(reviewRepositoryProvider).deleteMine();
      if (mounted) {
        Navigator.pop<ReviewSheetResult>(
          context,
          (deleted: true, awarded: false),
        );
      }
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Ulasan gagal dihapus. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final userId = ref.watch(userIdProvider).value;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ulasan Anda untuk RisuuMik',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          const Text(
            'Beri bintang dan ulasan untuk membantu perkembangan aplikasi.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                StarRow(
                  keyPrefix: 'bintang',
                  value: _rating,
                  onSelected:
                      _busy ? null : (n) => setState(() => _rating = n),
                ),
                const SizedBox(width: 8),
                Text(
                  '$_rating/5',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (userId != null) BanHint(userId: userId),
          TextField(
            key: const Key('komentar-ulasan'),
            controller: _comment,
            enabled: !_busy,
            minLines: 3,
            maxLines: 5,
            maxLength: kReviewMaxLength,
            decoration: const InputDecoration(
              hintText: 'Bagaimana pengalamanmu membaca di RisuuMik?',
              border: OutlineInputBorder(),
            ),
          ),
          if (error != null) ...[
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (widget.existing != null)
                TextButton.icon(
                  key: const Key('hapus-ulasan-saya'),
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus Ulasan'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _busy || _rating == 0 ? null : _send,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  widget.existing == null ? 'Kirim Ulasan' : 'Perbarui Ulasan',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
