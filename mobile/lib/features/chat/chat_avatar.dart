import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/user_avatar.dart';
import 'chat_controller.dart';
import 'chat_message.dart';
import 'chat_messages.dart';

/// Avatar pengirim; huruf awal bila URL tidak ada, ditolak, atau gagal dimuat.
class ChatAvatar extends ConsumerWidget {
  const ChatAvatar({super.key, required this.author, this.size = 36});

  final ChatAuthor author;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return UserAvatar(
      name: author.username,
      url: safeAvatarUrl(author.avatarUrl, ref.watch(supabaseUrlProvider)),
      size: size,
    );
  }
}
