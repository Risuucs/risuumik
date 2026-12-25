import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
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
    final url =
        safeAvatarUrl(author.avatarUrl, ref.watch(supabaseUrlProvider));
    final initial = Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(author.initial,
          style: TextStyle(fontSize: size * 0.4, color: AppColors.text)),
    );
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: url == null
            ? initial
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              ),
      ),
    );
  }
}
