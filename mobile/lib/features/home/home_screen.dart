import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/empty_state.dart';
import '../auth/providers.dart';
import 'widgets/account_header.dart';
import 'widgets/chat_preview.dart';
import 'widgets/guest_invite.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);
    final id = userId.value;
    return Scaffold(
      appBar: AppBar(title: const Text('RisuuMik')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (userId.hasValue && id == null) ...[
            const GuestInvite(),
          ] else if (id != null) ...[
            // Kunci per akun: ganti akun membuang tampilan akun lama.
            AccountHeader(key: ValueKey('header-$id'), userId: id),
            const SizedBox(height: 16),
            ChatPreview(key: ValueKey('chat-$id'), userId: id),
          ],
          const SizedBox(height: 24),
          const SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.menu_book_rounded,
              message: 'Belum ada komik',
            ),
          ),
        ],
      ),
    );
  }
}
