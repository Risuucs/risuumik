import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers.dart';

/// Keluar lalu kembali ke tab Profil. Bila sesi masih ada setelah gagal,
/// tampilkan pesan dan tetap di layar ini.
Future<void> signOutAndReturn(BuildContext context, WidgetRef ref) async {
  final repo = ref.read(authRepositoryProvider);
  try {
    await repo.signOut();
  } catch (_) {
    // Dinilai dari sesi di bawah, bukan dari error-nya.
  }
  if (!context.mounted) return;
  if (repo.currentUserId == null) {
    context.go('/profil');
  } else {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Gagal keluar. Coba lagi.')));
  }
}
