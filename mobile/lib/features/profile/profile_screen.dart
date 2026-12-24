import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Aksi diisi di Task 3 (layar Masuk dan Daftar).
            FilledButton(onPressed: () {}, child: const Text('Masuk')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () {}, child: const Text('Daftar')),
          ],
        ),
      ),
    );
  }
}
