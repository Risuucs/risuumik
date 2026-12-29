import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../level/level.dart';
import '../moderation/ban_rules.dart';
import '../moderation/moderation_repository.dart';
import 'admin_rules.dart';

Future<bool> showAdminConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('admin-confirm-ok'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return yes == true;
}

/// Dialog ubah EXP pengguna. Mengembalikan pesan hasil, atau null jika dibatalkan.
Future<String?> showExpDialog(
  BuildContext context, {
  required AdminUser user,
  required ModerationRepository repo,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _ExpDialog(user: user, repo: repo),
  );
}

class _ExpDialog extends StatefulWidget {
  const _ExpDialog({required this.user, required this.repo});

  final AdminUser user;
  final ModerationRepository repo;

  @override
  State<_ExpDialog> createState() => _ExpDialogState();
}

class _ExpDialogState extends State<_ExpDialog> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _busy = false;

  int? get _delta => int.tryParse(_amount.text.trim());

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final delta = _delta;
    if (!isValidExpDelta(delta)) return;
    if (needsExpConfirm(delta!)) {
      final ok = await showAdminConfirm(
        context,
        title: 'Kurangi ${formatNumberId(-delta)} EXP dari ${widget.user.username}?',
        confirmLabel: 'Ya, kurangi',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await widget.repo.adjustExp(
        targetId: widget.user.id,
        delta: delta,
        reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
      );
      if (!mounted) return;
      final prefix = delta > 0 ? '+' : '';
      Navigator.of(context).pop(
        'EXP ${widget.user.username} diubah $prefix${formatNumberId(delta)}.',
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop('Gagal mengubah EXP ${widget.user.username}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final delta = _delta;
    final valid = isValidExpDelta(delta);
    final nextExp = previewExp(widget.user.exp, delta);
    final nextLevel = levelFor(nextExp);
    final nextTitle =
        titleFor(nextLevel, isDeveloper: widget.user.isDeveloper);

    return AlertDialog(
      title: Text('Atur EXP ${widget.user.username}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in kAdminExpPresets)
                  ChoiceChip(
                    label: Text(
                      '${preset > 0 ? '+' : ''}${formatNumberId(preset)}',
                    ),
                    selected: delta == preset,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _amount.text = '$preset'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('exp-amount'),
              controller: _amount,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
              ],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Jumlah EXP',
                hintText: 'Mis. 250 atau -250',
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cardRaised,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 13),
                  children: [
                    TextSpan(
                      text:
                          '${formatNumberId(widget.user.exp)} EXP (Lv ${widget.user.level}) menjadi ',
                    ),
                    TextSpan(
                      text:
                          '${formatNumberId(nextExp)} EXP · Lv $nextLevel $nextTitle',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('exp-reason'),
              controller: _reason,
              enabled: !_busy,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Alasan (opsional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('exp-simpan'),
          onPressed: _busy || !valid ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Dialog blokir pengguna. Mengembalikan pesan hasil, atau null jika dibatalkan.
Future<String?> showBanDialog(
  BuildContext context, {
  required AdminUser user,
  required ModerationRepository repo,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _BanDialog(user: user, repo: repo),
  );
}

class _BanDialog extends StatefulWidget {
  const _BanDialog({required this.user, required this.repo});

  final AdminUser user;
  final ModerationRepository repo;

  @override
  State<_BanDialog> createState() => _BanDialogState();
}

class _BanDialogState extends State<_BanDialog> {
  int? _hours = 24;
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final label = banDurationLabel(_hours);
    final ok = await showAdminConfirm(
      context,
      title: 'Blokir ${widget.user.username} ($label)?',
      confirmLabel: 'Blokir',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.repo.banUser(
        targetId: widget.user.id,
        hours: _hours,
        reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop('${widget.user.username} diblokir ($label).');
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop('Gagal memblokir ${widget.user.username}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Blokir ${widget.user.username}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Akun tetap bisa masuk dan membaca, tetapi tidak bisa mengirim '
              'pesan, komentar, atau ulasan.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in kBanDurations)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: _hours == d.hours,
                    onSelected:
                        _busy ? null : (_) => setState(() => _hours = d.hours),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('ban-reason'),
              controller: _reason,
              enabled: !_busy,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Alasan (opsional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('ban-kirim'),
          onPressed: _busy ? null : _save,
          child: const Text('Blokir'),
        ),
      ],
    );
  }
}
