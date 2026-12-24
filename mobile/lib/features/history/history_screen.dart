import 'package:flutter/material.dart';

import '../../core/empty_state.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: const EmptyState(
        icon: Icons.history_rounded,
        message: 'Belum ada riwayat',
      ),
    );
  }
}
