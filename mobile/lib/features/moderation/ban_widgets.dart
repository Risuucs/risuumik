import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/theme.dart';
import 'ban_rules.dart';
import 'moderation_providers.dart';

const _banRed = Color(0xFFFCA5A5);
const _banBorder = Color(0x66F87171);
const _banBg = Color(0x1AEF4444);

/// Pembaruan waktu berkala agar sisa waktu blokir ikut berjalan.
mixin _BanClockMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Timer? _ticker;
  DateTime? _tickedNow;

  DateTime get now => _tickedNow ?? ref.watch(nowProvider);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _tickedNow = DateTime.now().toUtc());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

class _BanDetails extends StatelessWidget {
  const _BanDetails({required this.ban, required this.now});

  final BanStatus ban;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (!ban.detailsLoaded) {
      return const Text(
        'Detail blokir belum bisa dimuat.',
        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
      );
    }
    final until = ban.until;
    final reason = ban.reason;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardRaised,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            until == null ? 'Permanen' : formatRemainingBan(until, now),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFFFCD34D),
            ),
          ),
          if (until != null)
            Text(
              'Sampai ${formatWibDateTime(until)}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 13),
                children: [
                  const TextSpan(
                    text: 'Alasan: ',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  TextSpan(text: reason),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu status blokir di layar Profil. Akun normal tidak melihat apa pun.
class BanNoticeCard extends ConsumerStatefulWidget {
  const BanNoticeCard({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<BanNoticeCard> createState() => _BanNoticeCardState();
}

class _BanNoticeCardState extends ConsumerState<BanNoticeCard>
    with _BanClockMixin<BanNoticeCard> {
  @override
  Widget build(BuildContext context) {
    final ban = ref.watch(myBanStatusProvider(widget.userId)).value;
    if (ban == null || isBanExpired(ban, now)) return const SizedBox.shrink();
    return Container(
      key: const Key('ban-notice'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _banBg,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: _banBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0x26EF4444),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline, color: _banRed, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Akun Diblokir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _banRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BanDetails(ban: ban, now: now),
          const SizedBox(height: 10),
          const Text(
            'Akses mengirim obrolan, komentar, dan ulasan sedang dibatasi. '
            'Kamu tetap bisa membaca komik dan mengelola profil.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Pengingat tipis di dekat formulir chat, komentar, atau ulasan.
class BanHint extends ConsumerStatefulWidget {
  const BanHint({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<BanHint> createState() => _BanHintState();
}

class _BanHintState extends ConsumerState<BanHint>
    with _BanClockMixin<BanHint> {
  @override
  Widget build(BuildContext context) {
    final ban = ref.watch(myBanStatusProvider(widget.userId)).value;
    if (ban == null || isBanExpired(ban, now)) return const SizedBox.shrink();
    final suffix = ban.detailsLoaded
        ? ' · ${formatRemainingBan(ban.until, now)}'
        : '';
    return Container(
      key: const Key('ban-hint'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _banBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x4DF87171)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 14, color: _banRed),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Akun diblokir$suffix',
              style: const TextStyle(fontSize: 12, color: _banRed),
            ),
          ),
        ],
      ),
    );
  }
}

/// Popup saat kiriman ditolak karena `akun_diblokir`. Isian pengguna tidak disentuh.
Future<void> showBannedDialog(BuildContext context, BanStatus ban) {
  return showDialog<void>(
    context: context,
    builder: (context) => _BannedDialog(ban: ban),
  );
}

class _BannedDialog extends ConsumerStatefulWidget {
  const _BannedDialog({required this.ban});

  final BanStatus ban;

  @override
  ConsumerState<_BannedDialog> createState() => _BannedDialogState();
}

class _BannedDialogState extends ConsumerState<_BannedDialog>
    with _BanClockMixin<_BannedDialog> {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('banned-dialog'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0x26EF4444),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, color: _banRed, size: 22),
          ),
          const SizedBox(height: 12),
          const Text(
            'Akun Diblokir',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _banRed,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Akses pesan kamu sedang dibatasi sehingga belum bisa mengirim '
            'obrolan, komentar, atau ulasan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          _BanDetails(ban: widget.ban, now: now),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Mengerti'),
            ),
          ),
        ],
      ),
    );
  }
}
