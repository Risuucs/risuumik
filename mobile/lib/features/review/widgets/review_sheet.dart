import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../auth/providers.dart';
import '../../moderation/ban_widgets.dart';
import '../../moderation/moderation_providers.dart';
import '../review_providers.dart';
import '../review_repository.dart';
import 'star_row.dart';

/// Form ulasan. Ditutup dengan `true` bila tersimpan.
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
      await ref
          .read(reviewRepositoryProvider)
          .submit(_rating, _comment.text.trim());
      if (mounted) Navigator.pop(context, true);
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
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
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
          ),
        ],
      ),
    );
  }
}
