import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../auth/providers.dart';
import '../level/title_badge.dart';
import '../moderation/ban_widgets.dart';
import '../moderation/moderation_providers.dart';
import '../social/profile_link.dart';
import 'providers.dart';

class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection({super.key, required this.comicKey, this.chapter});

  final String comicKey;
  final double? chapter;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<CommentsSection> {
  final _input = TextEditingController();
  var _busy = false;

  CommentsRef get _at => (key: widget.comicKey, chapter: widget.chapter);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? userId,
    bool ignoreAlreadyDeleted = false,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) ref.invalidate(commentsProvider(_at));
    } on Object catch (e) {
      if (!mounted) return;
      if (ignoreAlreadyDeleted && e.toString().contains('sudah_dihapus')) {
        ref.invalidate(commentsProvider(_at));
        return;
      }
      if (userId != null &&
          await handleBannedError(context, ref, userId, e)) {
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _send(String userId) {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _run(
      () async {
        await ref
            .read(comicRepositoryProvider)
            .addComment(userId, widget.comicKey, text, chapter: widget.chapter);
        if (mounted) _input.clear();
      },
      userId: userId,
    );
  }

  Future<void> _adminDelete(String commentId) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus komentar pengguna lain?'),
        content: const Text('Tindakan ini tidak bisa dibatalkan.'),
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
    await _run(
      () => ref.read(moderationRepositoryProvider).deleteComment(commentId),
      ignoreAlreadyDeleted: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(userIdProvider).value;
    final isDeveloper = ref.watch(isDeveloperProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (userId == null)
            TextButton(
              onPressed: () => context.push('/masuk'),
              child: const Text('Masuk untuk berkomentar'),
            )
          else ...[
            BanHint(userId: userId),
            TextField(
              controller: _input,
              maxLength: 1000,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tulis komentar...',
                suffixIcon: IconButton(
                  tooltip: 'Kirim',
                  icon: const Icon(Icons.send),
                  onPressed: _busy ? null : () => _send(userId),
                ),
              ),
            ),
          ],
          ...ref.watch(commentsProvider(_at)).when<List<Widget>>(
                loading: () => const [SkeletonList(rows: 3)],
                error: (_, _) => [
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(commentsProvider(_at)),
                    child: const Text('Gagal memuat komentar. Coba lagi'),
                  ),
                ],
                data: (comments) => [
                  if (comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada komentar.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  for (final c in comments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ProfileLink(
                        tag: c.author.tagCode,
                        child: CircleAvatar(child: Text(c.author.initial)),
                      ),
                      title: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          ProfileLink(
                            tag: c.author.tagCode,
                            child: Text(c.author.username),
                          ),
                          TitleBadge(
                              level: c.author.level,
                              isDeveloper: c.author.isDeveloper),
                        ],
                      ),
                      subtitle: Text(c.content),
                      trailing: c.userId == userId
                          ? IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy
                                  ? null
                                  : () => _run(() => ref
                                      .read(comicRepositoryProvider)
                                      .deleteComment(c.id)),
                            )
                          : isDeveloper
                              ? IconButton(
                                  tooltip: 'Hapus (Developer)',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: _busy
                                      ? null
                                      : () => _adminDelete(c.id),
                                )
                              : null,
                    ),
                ],
              ),
        ],
      ),
    );
  }
}
