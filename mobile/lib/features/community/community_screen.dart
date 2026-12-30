import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/providers.dart';
import '../chat/chat_screen.dart';
import '../review/review_rules.dart';
import '../review/widgets/reviews_tab.dart';
import '../social/member_search.dart';
import 'announcements_tab.dart';
import 'leaderboard_tab.dart';

/// `/komunitas`: Ulasan, Obrolan, Cari Member, Leaderboard, dan Info.
class CommunityScreen extends ConsumerWidget {
  const CommunityScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userIdProvider);
    final userId = user.value;
    final Widget chat;
    if (userId != null) {
      chat = ChatBody(key: ValueKey(userId), userId: userId);
    } else if (user.isLoading) {
      chat = const SizedBox.shrink();
    } else {
      chat = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masuk untuk ikut obrolan.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/masuk'),
              child: const Text('Masuk'),
            ),
          ],
        ),
      );
    }
    return DefaultTabController(
      length: 5,
      initialIndex: initialTab == 'info'
          ? 4
          : initialTab == 'leaderboard'
              ? 3
              : communityTabIndex(initialTab),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Komunitas'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Ulasan'),
              Tab(text: 'Obrolan'),
              Tab(text: 'Cari Member'),
              Tab(text: 'Leaderboard'),
              Tab(text: 'Info'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const ReviewsTab(),
            chat,
            // Ganti akun membuang hasil milik akun lama.
            MemberSearch(key: ValueKey('cari-$userId'), viewerId: userId),
            LeaderboardTab(key: ValueKey('lb-$userId'), viewerId: userId),
            AnnouncementsTab(key: ValueKey('info-$userId'), viewerId: userId),
          ],
        ),
      ),
    );
  }
}
