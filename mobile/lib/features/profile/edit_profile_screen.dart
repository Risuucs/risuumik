import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../auth/auth_messages.dart';
import '../auth/auth_validators.dart';
import '../auth/leave_on_account_change.dart';
import '../auth/providers.dart';
import 'avatar_crop_screen.dart';
import 'avatar_image.dart';
import 'crop.dart';
import 'profile.dart';
import 'widgets/profile_avatar.dart';

const _maxBytes = 2 * 1024 * 1024;

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    leaveOnAccountChange(context, ref);
    final userId = ref.watch(userIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Profil')),
      body: userId == null
          ? const SizedBox.shrink()
          : ref.watch(profileProvider(userId)).when(
                // Muat ulang gagal setelah simpan: tetap tampilkan data.
                skipError: true,
                loading: () =>
                    const SkeletonList(),
                error: (error, stack) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Gagal memuat profil.'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(profileProvider(userId)),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
                data: (p) => _EditForm(profile: p, userId: userId),
              ),
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.profile, required this.userId});

  final Profile profile;
  final String userId;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.username);
  late final _handle = TextEditingController(text: widget.profile.handle);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  void _start() => setState(() {
        _busy = true;
        _error = null;
      });

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  Future<void> _saveIdentity() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _start();
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateIdentity(widget.userId,
              username: _name.text.trim(), handle: _handle.text)
          .timeout(kRequestTimeout);
      if (!mounted) return;
      ref.invalidate(profileProvider(widget.userId));
      context.pop();
    } on PostgrestException catch (e) {
      // 23505: melanggar indeks unik handle.
      _fail(e.code == '23505' ? 'Username sudah dipakai.' : authMessage(e));
    } catch (e) {
      _fail(authMessage(e));
    }
  }

  Future<void> _changePhoto() async {
    if (_busy) return;
    _start();
    try {
      final source = await ref.read(avatarPickerProvider).pick();
      if (!mounted) return;
      if (source == null) {
        setState(() => _busy = false);
        return;
      }
      final photo = await ref.read(avatarSourceProvider)(source);
      if (!mounted) return;
      final crop = await Navigator.of(context).push<Crop>(MaterialPageRoute(
          builder: (context) => AvatarCropScreen(source: photo)));
      if (!mounted) return;
      if (crop == null) {
        setState(() => _busy = false);
        return;
      }
      final jpeg =
          await ref.read(avatarProcessorProvider)(photo.image, crop);
      if (!mounted) return;
      if (jpeg.length > _maxBytes) {
        _fail('Foto terlalu besar.');
        return;
      }
      final url = await ref
          .read(avatarRepositoryProvider)
          .upload(widget.userId, jpeg)
          .timeout(kRequestTimeout);
      if (!mounted) return;
      await ref
          .read(profileRepositoryProvider)
          .updateAvatarUrl(widget.userId, url)
          .timeout(kRequestTimeout);
      if (!mounted) return;
      ref.invalidate(profileProvider(widget.userId));
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Foto diperbarui.')));
    } on AvatarFormatException {
      _fail('Format foto tidak didukung. Pakai JPG, PNG, atau WebP.');
    } catch (e) {
      _fail(authMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tombol kembali diabaikan selama menyimpan.
    return PopScope(
      canPop: !_busy,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: InkWell(
                key: const Key('ubah-foto'),
                customBorder: const CircleBorder(),
                onTap: _busy ? null : _changePhoto,
                child: Stack(
                  children: [
                    ProfileAvatar(profile: widget.profile, size: 120),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.cardRaised,
                        child: Icon(Icons.photo_camera_outlined,
                            size: 20, color: AppColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Ketuk foto untuk mengganti.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('nama'),
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nama'),
              validator: validateName,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('username'),
              controller: _handle,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [_LowerCase()],
              decoration: const InputDecoration(
                labelText: 'Username',
                prefixText: '@',
                helperText: 'Huruf kecil, angka, titik, atau _ (3-24).',
              ),
              validator: validateHandle,
              onFieldSubmitted: (value) => _saveIdentity(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            if (_busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            FilledButton(
              key: const Key('simpan-username'),
              onPressed: _busy ? null : _saveIdentity,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Huruf besar langsung dikecilkan saat mengetik.
class _LowerCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final lower = newValue.text.toLowerCase();
    // Sebagian huruf berubah panjang saat dikecilkan.
    return lower.length == newValue.text.length
        ? newValue.copyWith(text: lower)
        : TextEditingValue(
            text: lower,
            selection: TextSelection.collapsed(offset: lower.length),
          );
  }
}
