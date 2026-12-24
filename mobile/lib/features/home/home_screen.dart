import 'package:flutter/material.dart';

import '../../core/empty_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RisuuMik')),
      body: const EmptyState(
        icon: Icons.menu_book_rounded,
        message: 'Belum ada komik',
      ),
    );
  }
}
