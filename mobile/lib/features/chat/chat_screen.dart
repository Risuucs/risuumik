import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../core/wib.dart';
import '../auth/leave_on_account_change.dart';
import '../auth/providers.dart';
import '../level/title_badge.dart';
import '../moderation/ban_widgets.dart';
import '../moderation/moderation_providers.dart';
import '../social/profile_link.dart';
import 'chat_avatar.dart';
import 'chat_controller.dart';
import 'chat_message.dart';
import 'chat_messages.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    leaveOnAccountChange(context, ref);
    final userId = ref.watch(userIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Global Chat')),
      body: userId == null
          ? const SizedBox.shrink()
          : ChatBody(key: ValueKey(userId), userId: userId),
    );
  }
}

/// Isi obrolan; dipakai `/chat` dan tab Obrolan di Komunitas.
class ChatBody extends ConsumerStatefulWidget {
  const ChatBody({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<ChatBody> {
  final _input = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Selama layar terbuka, pesan yang tampil dianggap sudah dibaca.
    ref.listenManual(
      chatProvider(widget.userId),
      (previous, next) {
        if (next.hasValue) {
          ref.read(chatLastReadProvider(widget.userId).notifier).mark();
        }
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final invalid = validateChat(_input.text);
    setState(() {
      _error = invalid;
      _busy = invalid == null;
    });
    if (invalid != null) return;
    try {
      await ref.read(chatProvider(widget.userId).notifier).send(_input.text);
      if (!mounted) return;
      _input.clear();
      setState(() => _busy = false);
    } catch (e) {
      if (!mounted) return;
      final banned = await handleBannedError(context, ref, widget.userId, e);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = banned ? null : chatErrorMessage(e);
      });
    }
  }

  Future<void> _confirmDelete(ChatMessage message, {required bool mine}) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(mine ? 'Hapus pesan ini?' : 'Hapus pesan pengguna lain?'),
        content: mine ? null : const Text('Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      if (mine) {
        await ref.read(chatProvider(widget.userId).notifier).delete(message.id);
      } else {
        await ref.read(moderationRepositoryProvider).deleteMessage(message.id);
        await ref
            .read(chatProvider(widget.userId).notifier)
            .removeLocal(message.id);
      }
    } catch (e) {
      if (!mounted) return;
      if (!mine && e.toString().contains('sudah_dihapus')) {
        await ref
            .read(chatProvider(widget.userId).notifier)
            .removeLocal(message.id);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mine ? chatErrorMessage(e) : 'Gagal menghapus pesan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider(widget.userId));
    ref.watch(chatLastReadProvider(widget.userId));
    final now = ref.watch(nowProvider);
    final isDeveloper = ref.watch(isDeveloperProvider);
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: chat.when(
              skipError: true,
              loading: () => const SkeletonList(),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Gagal memuat chat.'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref
                          .read(chatProvider(widget.userId).notifier)
                          .reload(),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
              data: (messages) => messages.isEmpty
                  ? const Center(
                      child: Text('Belum ada pesan. Mulai obrolan.',
                          style: TextStyle(color: AppColors.textMuted)),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final m = messages[messages.length - 1 - index];
                        final mine = m.userId == widget.userId;
                        final canDelete = mine || isDeveloper;
                        return _MessageTile(
                          key: Key('pesan-${m.id}'),
                          message: m,
                          mine: mine,
                          time: formatChatTime(m.createdAt, now),
                          onLongPress: canDelete
                              ? () => _confirmDelete(m, mine: mine)
                              : null,
                        );
                      },
                    ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BanHint(userId: widget.userId),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('chat-input'),
                        controller: _input,
                        readOnly: _busy,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('chat-kirim'),
                      tooltip: 'Kirim',
                      icon: const Icon(Icons.send),
                      onPressed: _busy ? null : _send,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({
    super.key,
    required this.message,
    required this.mine,
    required this.time,
    required this.onLongPress,
  });

  final ChatMessage message;
  final bool mine;
  final String time;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final tag = message.author.tagCode;
    final avatar = ProfileLink(
      key: Key('avatar-${message.id}'),
      tag: tag,
      child: ChatAvatar(author: message.author),
    );
    final body = Flexible(
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: mine ? WrapAlignment.end : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              ProfileLink(
                key: Key('nama-${message.id}'),
                tag: tag,
                child: Text(message.author.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.accent)),
              ),
              TitleBadge(
                  level: message.author.level,
                  isDeveloper: message.author.isDeveloper),
            ],
          ),
          const SizedBox(height: 2),
          GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: mine ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(message.content),
            ),
          ),
          const SizedBox(height: 2),
          Text(time,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
    const gap = SizedBox(width: 8);
    const margin = SizedBox(width: 40);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: mine
            ? [margin, body, gap, avatar]
            : [avatar, gap, body, margin],
      ),
    );
  }
}
