import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../chat/chat_avatar.dart';
import '../../chat/chat_controller.dart';

/// Satu baris pratinjau Global Chat; ketuk membuka layar chat.
class ChatPreview extends ConsumerWidget {
  const ChatPreview({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = ref.watch(chatProvider(userId));
    final unread = ref.watch(unreadProvider(userId));
    return chat.when(
      skipError: true,
      loading: () => const Skeleton(
        width: double.infinity,
        height: 56,
        radius: 16,
      ),
      error: (error, stack) => Row(
        children: [
          const Expanded(child: Text('Gagal memuat chat.')),
          TextButton(
            onPressed: () =>
                ref.read(chatProvider(userId).notifier).reload(),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
      data: (messages) {
        final last = messages.isEmpty ? null : messages.last;
        return Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            key: const Key('baris-chat'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/chat'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const _GlobalPill(),
                  const SizedBox(width: 10),
                  if (last != null) ...[
                    ChatAvatar(author: last.author, size: 28),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      last == null
                          ? 'Belum ada pesan. Mulai obrolan.'
                          : '${last.author.username}: '
                              '${last.content.replaceAll(RegExp(r'\s+'), ' ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                  if (unread > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: const Key('badge-chat'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(unread > 9 ? '9+' : '$unread',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.text)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlobalPill extends StatelessWidget {
  const _GlobalPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text('Global',
          style: TextStyle(fontSize: 12, color: AppColors.text)),
    );
  }
}
