import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/announcement/announcement_modal.dart';
import '../features/auth/providers.dart';
import '../features/update/update_checker.dart';
import 'theme.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await maybeShowAnnouncement(context, ref);
      if (mounted) await maybeShowUpdateDialog(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomBar(
        currentIndex: shell.currentIndex,
        onTap: (i) {
          // Statistik Profil diambil ulang tiap tab dibuka.
          if (i == 4) ref.invalidate(readingStatsProvider);
          shell.goBranch(i, initialLocation: i == shell.currentIndex);
        },
      ),
    );
  }
}

class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_rounded, 'Beranda'),
    (Icons.explore_rounded, 'Explore'),
    (Icons.history_rounded, 'Riwayat'),
    (Icons.bookmarks_rounded, 'Koleksi'),
    (Icons.person_rounded, 'Profil'),
  ];
  static const _middle = 2;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const Border(top: BorderSide(color: AppColors.border)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < _items.length; i++) Expanded(child: _item(i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i) {
    final (icon, label) = _items[i];
    final active = i == currentIndex;
    final middle = i == _middle;
    final color = active ? AppColors.accent : AppColors.textMuted;

    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () => onTap(i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (middle)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.cardRaised,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(icon,
                    size: 30,
                    color: active ? AppColors.text : AppColors.textMuted),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(icon, color: color),
              ),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }
}
