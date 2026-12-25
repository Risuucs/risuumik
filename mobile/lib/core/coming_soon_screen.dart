import 'package:flutter/material.dart';

import 'theme.dart';

/// Layar sementara; diganti layar asli di Tugas 3 dan 4 Tahap 2.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(
        child: Text('Segera hadir',
            style: TextStyle(color: AppColors.textMuted)),
      ),
    );
  }
}
