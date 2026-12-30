import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
import 'chat_repository.dart';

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
  final _scroll = ScrollController();

  bool _busy = false;
  String? _error;
  ChatMessage? _replyTarget;

  // Slow mode 10 detik untuk non-developer.
  DateTime? _cooldownUntil;
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  // Tombol "Lompat ke terbaru".
  bool _nearBottom = true;
  final Set<String> _seenIds = {};
  bool _initializedSeen = false;
  int _unreadNewCount = 0;

  // Typing indicator (Supabase Realtime Presence, in-memory tanpa DB).
  RealtimeChannel? _presenceChannel;
  String _myUsername = 'Pembaca';
  DateTime? _lastTypingSent;
  Timer? _stopTypingTimer;
  List<String> _typingUsers = const [];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _initPresence();
    // Selama layar terbuka, pesan yang tampil dianggap sudah dibaca.
    ref.listenManual(
      chatProvider(widget.userId),
      (previous, next) {
        final messages = next.value;
        if (messages != null) {
          ref.read(chatLastReadProvider(widget.userId).notifier).mark();
          _handleIncomingMessages(messages);
        }
      },
      fireImmediately: true,
    );
  }

  void _initPresence() {
    try {
      final client = Supabase.instance.client;
      final channel = client.channel(
        'global_chat_presence',
        opts: RealtimeChannelConfig(key: widget.userId),
      );
      _presenceChannel = channel;
      channel.onPresenceSync((_) {
        if (!mounted) return;
        final states = channel.presenceState();
        final names = <String>{};
        for (final single in states) {
          if (single.key == widget.userId) continue;
          final typing = single.presences.any(
            (p) => p.payload['typing'] == true,
          );
          if (typing) {
            final username = single.presences
                .map((p) => p.payload['username']?.toString())
                .whereType<String>()
                .firstOrNull;
            names.add(username ?? 'Seseorang');
          }
        }
        setState(() => _typingUsers = names.toList());
      }).subscribe();
    } on Object {
      // Abaikan pada environment tes tanpa `Supabase.initialize()`.
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final near = _scroll.offset < 120;
    if (near != _nearBottom || (near && _unreadNewCount > 0)) {
      setState(() {
        _nearBottom = near;
        if (near) _unreadNewCount = 0;
      });
    }
  }

  void _handleIncomingMessages(List<ChatMessage> messages) {
    if (!_initializedSeen) {
      _initializedSeen = true;
      _seenIds.addAll(messages.map((m) => m.id));
      return;
    }
    var addedOthers = 0;
    for (final m in messages) {
      if (_seenIds.add(m.id) && m.userId != widget.userId) {
        addedOthers++;
      }
    }
    if (addedOthers > 0 && !_nearBottom && mounted) {
      setState(() => _unreadNewCount += addedOthers);
    }
  }

  void _jumpToLatest() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
    setState(() {
      _nearBottom = true;
      _unreadNewCount = 0;
    });
  }

  void _startCooldown() {
    final isDeveloper = ref.read(isDeveloperProvider);
    if (isDeveloper) return;
    _cooldownTimer?.cancel();
    _cooldownUntil = DateTime.now().add(
      const Duration(seconds: kChatSlowModeSeconds),
    );
    setState(() => _cooldownSeconds = kChatSlowModeSeconds);
    _cooldownTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      final target = _cooldownUntil;
      if (!mounted || target == null) {
        timer.cancel();
        return;
      }
      final left = target.difference(DateTime.now()).inMilliseconds;
      if (left <= 0) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds = (left / 1000).ceil());
      }
    });
  }

  void _clearTyping() {
    _stopTypingTimer?.cancel();
    _stopTypingTimer = null;
    final channel = _presenceChannel;
    if (channel != null) {
      try {
        unawaited(channel.track({
          'user_id': widget.userId,
          'username': _myUsername,
          'typing': false,
        }));
      } on Object {
        // Abaikan error presence.
      }
    }
  }

  void _onInputChanged(String _) {
    final channel = _presenceChannel;
    if (channel == null) return;
    final now = DateTime.now();
    if (_lastTypingSent == null ||
        now.difference(_lastTypingSent!) >= const Duration(seconds: 3)) {
      _lastTypingSent = now;
      try {
        unawaited(channel.track({
          'user_id': widget.userId,
          'username': _myUsername,
          'typing': true,
        }));
      } on Object {
        // Abaikan error presence.
      }
    }
    _stopTypingTimer?.cancel();
    _stopTypingTimer = Timer(const Duration(seconds: 4), _clearTyping);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _input.dispose();
    _cooldownTimer?.cancel();
    _stopTypingTimer?.cancel();
    final channel = _presenceChannel;
    if (channel != null) {
      try {
        unawaited(Supabase.instance.client.removeChannel(channel));
      } on Object {
        // Abaikan error cleanup.
      }
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _cooldownSeconds > 0) return;
    final invalid = validateChat(_input.text);
    setState(() {
      _error = invalid;
      _busy = invalid == null;
    });
    if (invalid != null) return;
    _clearTyping();
    final replyToId = _replyTarget?.id;
    try {
      await ref
          .read(chatProvider(widget.userId).notifier)
          .send(_input.text, replyToId: replyToId);
      if (!mounted) return;
      _input.clear();
      setState(() {
        _busy = false;
        _replyTarget = null;
      });
      _startCooldown();
      _jumpToLatest();
    } catch (e) {
      if (!mounted) return;
      final banned = await handleBannedError(context, ref, widget.userId, e);
      if (!mounted) return;
      if (e.toString().contains('slow_mode_active')) {
        _startCooldown();
      }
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
    final profile = ref.watch(profileProvider(widget.userId)).value;
    if (profile != null && profile.username.isNotEmpty) {
      _myUsername = profile.username;
    }

    final typingText = _typingUsers.isEmpty
        ? null
        : _typingUsers.length == 1
            ? '${_typingUsers.first} sedang mengetik...'
            : _typingUsers.length == 2
                ? '${_typingUsers[0]} dan ${_typingUsers[1]} sedang mengetik...'
                : '${_typingUsers[0]} dan ${_typingUsers.length - 1} lainnya sedang mengetik...';

    final replyTarget = _replyTarget;
    final cooling = _cooldownSeconds > 0;

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                chat.when(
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
                  data: (messages) {
                    if (messages.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada pesan. Mulai obrolan.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      );
                    }
                    final byId = {for (final msg in messages) msg.id: msg};
                    return ListView.builder(
                      controller: _scroll,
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
                          parent: m.replyToId == null ? null : byId[m.replyToId],
                          mine: mine,
                          time: formatChatTime(m.createdAt, now),
                          onReply: () => setState(() => _replyTarget = m),
                          onLongPress: canDelete
                              ? () => _confirmDelete(m, mine: mine)
                              : null,
                        );
                      },
                    );
                  },
                ),
                if (_unreadNewCount > 0)
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        onPressed: _jumpToLatest,
                        icon: const Icon(Icons.arrow_downward, size: 16),
                        label: Text('$_unreadNewCount pesan baru · Lompat ke terbaru'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (typingText != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                child: Text(
                  typingText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BanHint(userId: widget.userId),
                if (replyTarget != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6, right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardRaised,
                      borderRadius: BorderRadius.circular(kControlRadius),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.reply, size: 16, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Membalas ${replyTarget.author.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                              Text(
                                replyTarget.content,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Batal balas',
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => setState(() => _replyTarget = null),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('chat-input'),
                        controller: _input,
                        readOnly: _busy,
                        minLines: 1,
                        maxLines: 4,
                        onChanged: _onInputChanged,
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('chat-kirim'),
                      tooltip: cooling ? 'Tunggu ${_cooldownSeconds}s' : 'Kirim',
                      icon: cooling
                          ? Text(
                              '${_cooldownSeconds}s',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            )
                          : const Icon(Icons.send),
                      onPressed: (_busy || cooling) ? null : _send,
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
    required this.parent,
    required this.mine,
    required this.time,
    required this.onReply,
    required this.onLongPress,
  });

  final ChatMessage message;
  final ChatMessage? parent;
  final bool mine;
  final String time;
  final VoidCallback onReply;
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
                child: Text(
                  message.author.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.accent),
                ),
              ),
              TitleBadge(
                level: message.author.level,
                isDeveloper: message.author.isDeveloper,
              ),
              if (message.isPinned)
                const Icon(Icons.push_pin, size: 12, color: AppColors.accent),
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
                border: Border.all(
                  color: message.isPinned ? AppColors.accent : AppColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.replyToId != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                        border: const Border(
                          left: BorderSide(color: AppColors.accent, width: 2),
                        ),
                      ),
                      child: parent != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  parent!.author.username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                                Text(
                                  parent!.content,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            )
                          : const Text(
                              'Pesan telah dihapus',
                              style: TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: AppColors.textMuted,
                              ),
                            ),
                    ),
                  Text(message.content),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onReply,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.reply, size: 12, color: AppColors.textMuted),
                      SizedBox(width: 2),
                      Text(
                        'Balas',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
