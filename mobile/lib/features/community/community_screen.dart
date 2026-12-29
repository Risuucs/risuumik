import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/providers.dart';
import '../chat/chat_screen.dart';
import '../review/review_rules.dart';
import '../review/widgets/reviews_tab.dart';
import '../social/member_search.dart';

/// `/komunitas`: Obrolan, Cari Member, dan Ulasan.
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
      length: 3,
      initialIndex: communityTabIndex(initialTab),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Komunitas'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Obrolan'),
              Tab(text: 'Cari Member'),
              Tab(text: 'Ulasan'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            chat,
            // Ganti akun membuang hasil milik akun lama.
            MemberSearch(key: ValueKey('cari-$userId'), viewerId: userId),
            const ReviewsTab(),
          ],
        ),
      ),
    );
  }
}
