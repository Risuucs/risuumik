import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../auth/providers.dart';

const kAnnouncementEmojis = ['👍', '❤️', '🔥', '😂', '😮', '🎉'];
const _kPreviewLimit = 280;

class CommunityAnnouncement {
  const CommunityAnnouncement({
    required this.id,
    required this.authorId,
    required this.title,
    required this.content,
    required this.imageUrl,
    required this.isPinned,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CommunityAnnouncement.fromMap(Map<String, dynamic> map) {
    return CommunityAnnouncement(
      id: map['id']?.toString() ?? '',
      authorId: map['author_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      imageUrl: map['image_url'] as String?,
      isPinned: map['is_pinned'] == true,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  final String id;
  final String authorId;
  final String title;
  final String content;
  final String? imageUrl;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class AnnouncementReactionRow {
  const AnnouncementReactionRow({
    required this.announcementId,
    required this.userId,
    required this.emoji,
  });

  factory AnnouncementReactionRow.fromMap(Map<String, dynamic> map) {
    return AnnouncementReactionRow(
      announcementId: map['announcement_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      emoji: map['emoji']?.toString() ?? '',
    );
  }

  final String announcementId;
  final String userId;
  final String emoji;
}

class ReactionToggleResult {
  const ReactionToggleResult({required this.active, required this.count});

  final bool active;
  final int count;
}

abstract class AnnouncementsRepository {
  Future<List<CommunityAnnouncement>> fetchAnnouncements();
  Future<List<AnnouncementReactionRow>> fetchReactions();
  Future<ReactionToggleResult> toggleReaction(String announcementId, String emoji);
  Future<CommunityAnnouncement> createAnnouncement({
    required String authorId,
    required String title,
    required String content,
    String? imageUrl,
    required bool isPinned,
  });
  Future<CommunityAnnouncement> updateAnnouncement({
    required String id,
    required String title,
    required String content,
    String? imageUrl,
    required bool isPinned,
  });
  Future<void> deleteAnnouncement(String id);
}

class SupabaseAnnouncementsRepository implements AnnouncementsRepository {
  SupabaseAnnouncementsRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _db => _client ?? Supabase.instance.client;

  @override
  Future<List<CommunityAnnouncement>> fetchAnnouncements() async {
    final rows = await _db
        .from('community_announcements')
        .select()
        .order('is_pinned', ascending: false)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(CommunityAnnouncement.fromMap)
        .toList();
  }

  @override
  Future<List<AnnouncementReactionRow>> fetchReactions() async {
    final rows = await _db
        .from('announcement_reactions')
        .select('announcement_id,user_id,emoji');
    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(AnnouncementReactionRow.fromMap)
        .toList();
  }

  @override
  Future<ReactionToggleResult> toggleReaction(
    String announcementId,
    String emoji,
  ) async {
    final res = await _db.rpc<dynamic>(
      'toggle_announcement_reaction',
      params: {'p_announcement_id': announcementId, 'p_emoji': emoji},
    );
    final map = res is Map<String, dynamic> ? res : const <String, dynamic>{};
    final rawCount = map['count'];
    final count = rawCount is num ? rawCount.toInt() : 0;
    return ReactionToggleResult(active: map['active'] == true, count: count);
  }

  @override
  Future<CommunityAnnouncement> createAnnouncement({
    required String authorId,
    required String title,
    required String content,
    String? imageUrl,
    required bool isPinned,
  }) async {
    final row = await _db
        .from('community_announcements')
        .insert({
          'author_id': authorId,
          'title': title,
          'content': content,
          'image_url': imageUrl,
          'is_pinned': isPinned,
        })
        .select()
        .single();
    return CommunityAnnouncement.fromMap(row);
  }

  @override
  Future<CommunityAnnouncement> updateAnnouncement({
    required String id,
    required String title,
    required String content,
    String? imageUrl,
    required bool isPinned,
  }) async {
    final row = await _db
        .from('community_announcements')
        .update({
          'title': title,
          'content': content,
          'image_url': imageUrl,
          'is_pinned': isPinned,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();
    return CommunityAnnouncement.fromMap(row);
  }

  @override
  Future<void> deleteAnnouncement(String id) async {
    await _db.from('community_announcements').delete().eq('id', id);
  }
}

final announcementsRepositoryProvider = Provider<AnnouncementsRepository>(
  (ref) => SupabaseAnnouncementsRepository(),
);

String _formatDate(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$d/$m/${dt.year} $h:$min';
}

/// Tab `#pengumuman` (Info): baca + reaksi emoji; CRUD khusus Developer.
class AnnouncementsTab extends ConsumerStatefulWidget {
  const AnnouncementsTab({super.key, required this.viewerId});

  final String? viewerId;

  @override
  ConsumerState<AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends ConsumerState<AnnouncementsTab>
    with AutomaticKeepAliveClientMixin {
  List<CommunityAnnouncement> _items = [];
  List<AnnouncementReactionRow> _reactions = [];
  final Set<String> _expanded = {};
  var _loading = true;
  var _failed = false;
  String? _busyReactionKey;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  List<CommunityAnnouncement> _sorted(List<CommunityAnnouncement> list) {
    final copy = [...list];
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final repo = ref.read(announcementsRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.fetchAnnouncements(),
        repo.fetchReactions(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = _sorted(results[0] as List<CommunityAnnouncement>);
        _reactions = results[1] as List<AnnouncementReactionRow>;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _toggleReaction(String announcementId, String emoji) async {
    final viewerId = widget.viewerId;
    if (viewerId == null) {
      _snack('Masuk untuk memberi reaksi.');
      return;
    }
    final key = '$announcementId:$emoji';
    if (_busyReactionKey == key) return;
    setState(() => _busyReactionKey = key);
    try {
      final res = await ref
          .read(announcementsRepositoryProvider)
          .toggleReaction(announcementId, emoji);
      if (!mounted) return;
      setState(() {
        _reactions = _reactions
            .where((r) => !(r.announcementId == announcementId &&
                r.userId == viewerId &&
                r.emoji == emoji))
            .toList();
        if (res.active) {
          _reactions.add(AnnouncementReactionRow(
            announcementId: announcementId,
            userId: viewerId,
            emoji: emoji,
          ));
        }
        _busyReactionKey = null;
      });
    } on Object catch (err) {
      if (!mounted) return;
      setState(() => _busyReactionKey = null);
      final text = err.toString().contains('akun_diblokir')
          ? 'Akun kamu sedang diblokir.'
          : 'Gagal memperbarui reaksi.';
      _snack(text);
    }
  }

  Future<void> _openEditor({CommunityAnnouncement? existing}) async {
    final viewerId = widget.viewerId;
    if (viewerId == null) return;
    final result = await showDialog<_AnnouncementDraft>(
      context: context,
      builder: (_) => _AnnouncementDialog(existing: existing),
    );
    if (result == null) return;
    final repo = ref.read(announcementsRepositoryProvider);
    try {
      if (existing == null) {
        final created = await repo.createAnnouncement(
          authorId: viewerId,
          title: result.title,
          content: result.content,
          imageUrl: result.imageUrl,
          isPinned: result.isPinned,
        );
        if (!mounted) return;
        setState(() => _items = _sorted([created, ..._items]));
      } else {
        final updated = await repo.updateAnnouncement(
          id: existing.id,
          title: result.title,
          content: result.content,
          imageUrl: result.imageUrl,
          isPinned: result.isPinned,
        );
        if (!mounted) return;
        setState(() {
          _items = _sorted(
            _items.map((e) => e.id == existing.id ? updated : e).toList(),
          );
        });
      }
    } on Object {
      _snack('Gagal menyimpan pengumuman.');
    }
  }

  Future<void> _togglePin(CommunityAnnouncement item) async {
    try {
      final updated =
          await ref.read(announcementsRepositoryProvider).updateAnnouncement(
                id: item.id,
                title: item.title,
                content: item.content,
                imageUrl: item.imageUrl,
                isPinned: !item.isPinned,
              );
      if (!mounted) return;
      setState(() {
        _items = _sorted(
          _items.map((e) => e.id == item.id ? updated : e).toList(),
        );
      });
    } on Object {
      _snack('Gagal mengubah status pin.');
    }
  }

  Future<void> _delete(CommunityAnnouncement item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pengumuman?'),
        content: Text('"${item.title}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(announcementsRepositoryProvider).deleteAnnouncement(item.id);
      if (!mounted) return;
      setState(() {
        _items = _items.where((e) => e.id != item.id).toList();
        _reactions = _reactions
            .where((r) => r.announcementId != item.id)
            .toList();
      });
    } on Object {
      _snack('Gagal menghapus pengumuman.');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final viewerId = widget.viewerId;
    final isDeveloper = viewerId != null &&
        (ref.watch(profileProvider(viewerId)).value?.isDeveloper ?? false);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#pengumuman',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Info dan pembaruan resmi dari Developer.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (isDeveloper)
                FilledButton.icon(
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Buat'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_failed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Gagal memuat pengumuman. Periksa koneksi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _refresh,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          else if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Belum ada pengumuman dari Developer.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (final item in _items)
              _AnnouncementCard(
                key: ValueKey(item.id),
                item: item,
                reactions: _reactions
                    .where((r) => r.announcementId == item.id)
                    .toList(),
                viewerId: viewerId,
                isDeveloper: isDeveloper,
                expanded: _expanded.contains(item.id),
                busyReactionKey: _busyReactionKey,
                onToggleExpand: () => setState(() {
                  if (_expanded.contains(item.id)) {
                    _expanded.remove(item.id);
                  } else {
                    _expanded.add(item.id);
                  }
                }),
                onToggleReaction: (emoji) => _toggleReaction(item.id, emoji),
                onTogglePin: () => _togglePin(item),
                onEdit: () => _openEditor(existing: item),
                onDelete: () => _delete(item),
              ),
        ],
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    super.key,
    required this.item,
    required this.reactions,
    required this.viewerId,
    required this.isDeveloper,
    required this.expanded,
    required this.busyReactionKey,
    required this.onToggleExpand,
    required this.onToggleReaction,
    required this.onTogglePin,
    required this.onEdit,
    required this.onDelete,
  });

  final CommunityAnnouncement item;
  final List<AnnouncementReactionRow> reactions;
  final String? viewerId;
  final bool isDeveloper;
  final bool expanded;
  final String? busyReactionKey;
  final VoidCallback onToggleExpand;
  final ValueChanged<String> onToggleReaction;
  final VoidCallback onTogglePin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isLong = item.content.length > _kPreviewLimit;
    final shownContent = isLong && !expanded
        ? '${item.content.substring(0, _kPreviewLimit).trimRight()}...'
        : item.content;
    final imageUrl = item.imageUrl;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(
          color: item.isPinned
              ? AppColors.accent.withValues(alpha: 0.6)
              : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (item.isPinned)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.push_pin,
                                      size: 11, color: AppColors.accent),
                                  SizedBox(width: 3),
                                  Text(
                                    'PINNED',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            _formatDate(item.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textDim,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDeveloper)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: item.isPinned ? 'Lepas sematan' : 'Sematkan',
                        icon: const Icon(Icons.push_pin_outlined, size: 18),
                        onPressed: onTogglePin,
                      ),
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: onEdit,
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
              ],
            ),
            if (imageUrl != null && imageUrl.startsWith('https://')) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(kControlRadius),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              shownContent,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textMuted,
              ),
            ),
            if (isLong)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onToggleExpand,
                child: Text(expanded ? 'Tutup' : 'Selengkapnya'),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final emoji in kAnnouncementEmojis)
                  _buildReactionChip(emoji),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionChip(String emoji) {
    final matching = reactions.where((r) => r.emoji == emoji);
    final count = matching.length;
    final active =
        viewerId != null && matching.any((r) => r.userId == viewerId);
    final busy = busyReactionKey == '${item.id}:$emoji';

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: busy ? null : () => onToggleReaction(emoji),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.cardRaised,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.text : AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnnouncementDraft {
  const _AnnouncementDraft({
    required this.title,
    required this.content,
    required this.imageUrl,
    required this.isPinned,
  });

  final String title;
  final String content;
  final String? imageUrl;
  final bool isPinned;
}

class _AnnouncementDialog extends StatefulWidget {
  const _AnnouncementDialog({this.existing});

  final CommunityAnnouncement? existing;

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
  late final TextEditingController _title;
  late final TextEditingController _content;
  late final TextEditingController _imageUrl;
  late bool _isPinned;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _content = TextEditingController(text: widget.existing?.content ?? '');
    _imageUrl = TextEditingController(text: widget.existing?.imageUrl ?? '');
    _isPinned = widget.existing?.isPinned ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    final content = _content.text.trim();
    final image = _imageUrl.text.trim();
    if (title.isEmpty || title.length > 120) {
      setState(() => _error = 'Judul wajib 1 sampai 120 karakter.');
      return;
    }
    if (content.isEmpty || content.length > 4000) {
      setState(() => _error = 'Isi wajib 1 sampai 4000 karakter.');
      return;
    }
    if (image.isNotEmpty && !image.startsWith('https://')) {
      setState(() => _error = 'URL gambar harus diawali https://.');
      return;
    }
    Navigator.of(context).pop(_AnnouncementDraft(
      title: title,
      content: content,
      imageUrl: image.isEmpty ? null : image,
      isPinned: _isPinned,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Pengumuman' : 'Pengumuman Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),
            TextField(
              controller: _title,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Judul'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _content,
              maxLines: 4,
              maxLength: 4000,
              decoration: const InputDecoration(labelText: 'Isi pengumuman'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _imageUrl,
              decoration: const InputDecoration(
                labelText: 'URL gambar (opsional, https://)',
              ),
            ),
            CheckboxListTile(
              value: _isPinned,
              contentPadding: EdgeInsets.zero,
              title: const Text('Sematkan (PINNED)', style: TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _isPinned = v == true),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEdit ? 'Simpan' : 'Publikasikan'),
        ),
      ],
    );
  }
}
