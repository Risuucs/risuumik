import 'package:flutter/material.dart';

import '../../core/empty_state.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Koleksi'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorit'),
              Tab(text: 'Diunduh'),
              Tab(text: 'Status Baca'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EmptyState(
              icon: Icons.favorite_border_rounded,
              message: 'Belum ada favorit',
            ),
            EmptyState(
              icon: Icons.download_rounded,
              message: 'Belum ada unduhan',
            ),
            EmptyState(
              icon: Icons.bookmarks_outlined,
              message: 'Belum ada status baca',
            ),
          ],
        ),
      ),
    );
  }
}
