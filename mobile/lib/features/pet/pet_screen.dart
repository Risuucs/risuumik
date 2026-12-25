import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/auth_messages.dart';
import '../auth/providers.dart';
import '../profile/profile.dart';
import 'pet_validators.dart';

class PetScreen extends ConsumerWidget {
  const PetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keluar atau ganti akun: tinggalkan layar milik akun lama.
    ref.listen(userIdProvider, (previous, next) {
      final old = previous?.value;
      if (old != null && next.value != old) context.go('/profil');
    });
    final userId = ref.watch(userIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Pet')),
      body: userId == null ? const SizedBox.shrink() : _PetBody(userId: userId),
    );
  }
}

class _PetBody extends ConsumerWidget {
  const _PetBody({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(profileProvider(userId)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gagal memuat profil.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(profileProvider(userId)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (p) => _PetView(profile: p, userId: userId),
        );
  }
}

class _PetView extends StatelessWidget {
  const _PetView({required this.profile, required this.userId});

  final Profile profile;
  final String userId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ClipOval(
              child: Image.asset('assets/images/risuumik_logo.jpg',
                  width: 160, height: 160, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(profile.petName,
                    key: const Key('nama-pet'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w600)),
              ),
              IconButton(
                key: const Key('ubah-nama-pet'),
                tooltip: 'Ubah nama pet',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => _RenameDialog(
                      userId: userId, currentName: profile.petName),
                ),
              ),
            ],
          ),
          Text('Lvl. ${profile.petLevel}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.accent)),
          const SizedBox(height: 24),
          Text('EXP ${profile.petExpInLevel} / $kExpPerLevel',
              style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: profile.petExpInLevel / kExpPerLevel,
              minHeight: 8,
              backgroundColor: AppColors.cardRaised,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 24),
          // Selalu "senang": `pet_mood` hanya bisa diubah server.
          const Text('Suasana: senang', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          const Text(
            'Risuu tumbuh saat kamu selesai membaca chapter. '
            'Mulai baca untuk menambah EXP-nya.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _RenameDialog extends ConsumerStatefulWidget {
  const _RenameDialog({required this.userId, required this.currentName});

  final String userId;
  final String currentName;

  @override
  ConsumerState<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends ConsumerState<_RenameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.currentName);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updatePetName(widget.userId, _name.text.trim());
      if (!mounted) return;
      ref.invalidate(profileProvider(widget.userId));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tombol kembali diabaikan selama menyimpan.
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Ubah nama pet'),
        scrollable: true,
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('pet-name'),
                controller: _name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama pet'),
                validator: validatePetName,
                onFieldSubmitted: (value) => _save(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('simpan-nama-pet'),
            onPressed: _busy ? null : _save,
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
