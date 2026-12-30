import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_error.dart';
import '../../sources/ui/challenge_webview_screen.dart';
import '../../sources/ui/cover_image.dart';
import '../auth/providers.dart';
import 'chapter_list.dart';
import 'comic_repository.dart';
import 'comments_section.dart';
import 'download_store.dart';
import 'downloads.dart';
import 'providers.dart';
import 'reader_screen.dart';

const _chapterHeight = 76.0;
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String _capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

class ComicDetailScreen extends ConsumerStatefulWidget {
  const ComicDetailScreen({
    super.key,
    required this.sourceId,
    required this.slug,
  });

  final String sourceId;
  final String slug;

  @override
  ConsumerState<ComicDetailScreen> createState() => _ComicDetailState();
}

class _ComicDetailState extends ConsumerState<ComicDetailScreen> {
  var _tab = 0;
  var _query = '';
  var _newestFirst = true;
  var _expanded = false;
  var _saving = false;
  var _queued = const <String, double>{};
  var _downloaded = const <String>{};
  final _scroll = ScrollController();
  final _toolbarKey = GlobalKey();

  ComicRef get _comic => (sourceId: widget.sourceId, slug: widget.slug);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(ComicDetail detail) async {
    final userId = ref.read(userIdProvider).value;
    if (userId == null) {
      context.push('/masuk');
      return;
    }
    if (_saving) return;
    _saving = true;
    final favorite = !(ref.read(favoriteProvider(_comic)).value ?? false);
    try {
      await ref
          .read(comicRepositoryProvider)
          .setFavorite(userId, detail, favorite: favorite);
      if (!mounted) return;
      ref.invalidate(favoriteProvider(_comic));
      ref.invalidate(favoritesProvider);
      _toast(
        context,
        favorite ? 'Ditambahkan ke favorit' : 'Dihapus dari favorit',
      );
    } on Object {
      if (mounted) _toast(context, 'Gagal menyimpan favorit');
    } finally {
      _saving = false;
    }
  }

  Future<void> _share(ComicDetail detail) async {
    final link = detail.sourceId == 'mangadex'
        ? '\nhttps://mangadex.org/title/${detail.slug}'
        : '';
    await Clipboard.setData(ClipboardData(text: '${detail.title}$link'));
    if (mounted) _toast(context, 'Disalin, tinggal tempel untuk dibagikan');
  }

  void _otherSources(ComicDetail detail) {
    final search = ref.read(sourceManagerProvider).findAlternatives(
          detail.title,
          excludeSourceId: detail.sourceId,
        );
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => FutureBuilder<List<ComicSummary>>(
        future: search,
        builder: (_, result) {
          final items = result.data;
          if (items == null) {
            return const SizedBox(
              height: 160,
              child: SkeletonList(rows: 2),
            );
          }
          if (items.isEmpty) {
            return const SizedBox(
              height: 160,
              child: Center(child: Text('Tidak ada sumber lain.')),
            );
          }
          return ListView(
            shrinkWrap: true,
            children: [
              for (final item in items)
                ListTile(
                  title: Text(item.title),
                  subtitle: Text(item.sourceId),
                  onTap: () {
                    Navigator.pop(sheet);
                    context.pushReplacement(comicPath(item));
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _read(ComicChapter chapter) => context.push(
        readerPath(widget.sourceId, widget.slug, chapter.slug),
      );

  DownloadInfo _downloadInfo(ComicData data, ComicChapter chapter) => DownloadInfo(
        sourceId: widget.sourceId,
        sourceName: data.sourceName,
        comicSlug: widget.slug,
        comicTitle: data.detail.title,
        chapterSlug: chapter.slug,
        chapterTitle: chapterLabel(chapter),
        number: chapter.number,
        type: data.detail.type,
      );

  Future<void> _pickDownloads(ComicData data) async {
    final saved = {
      for (final d in ref.read(downloadListProvider).value ?? const [])
        d.key,
    };
    final available = [
      for (final c in data.chapters)
        if (!saved.contains(downloadKey(widget.sourceId, c.slug))) c,
    ];
    final selected = <ComicChapter>{};
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (_, update) => SizedBox(
          height: MediaQuery.sizeOf(sheet).height * 0.7,
          child: Column(
            children: [
              CheckboxListTile(
                title: const Text('Pilih semua'),
                value: available.isNotEmpty &&
                    selected.length == available.length,
                onChanged: (on) => update(() {
                  selected.clear();
                  if (on ?? false) selected.addAll(available);
                }),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: available.length,
                  itemBuilder: (_, i) => CheckboxListTile(
                    title: Text(chapterLabel(available[i])),
                    value: selected.contains(available[i]),
                    onChanged: (on) => update(() => (on ?? false)
                        ? selected.add(available[i])
                        : selected.remove(available[i])),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: selected.isEmpty
                        ? null
                        : () => Navigator.pop(sheet, true),
                    child: Text('Unduh (${selected.length})'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final queue = ref.read(downloadQueueProvider.notifier);
    // Bab terlama diunduh lebih dulu.
    for (final chapter in data.chapters.reversed) {
      if (selected.contains(chapter)) queue.add(_downloadInfo(data, chapter));
    }
    _toast(context, 'Mengunduh. Jangan tutup aplikasi sampai selesai.');
  }

  Widget _downloadStatus(ComicData data, ComicChapter chapter) {
    final info = _downloadInfo(data, chapter);
    final progress = _queued[info.key];
    final done = _downloaded.contains(info.key);
    final queue = ref.read(downloadQueueProvider.notifier);
    if (done) {
      return IconButton(
        tooltip: 'Hapus unduhan',
        icon: const Icon(Icons.download_done, color: AppColors.accent),
        onPressed: () async {
          await queue.remove(info);
          if (mounted) _toast(context, 'Unduhan dihapus');
        },
      );
    }
    if (progress == null) return const Icon(Icons.chevron_right);
    if (progress < 0) {
      return IconButton(
        tooltip: 'Gagal, coba lagi',
        icon: const Icon(Icons.error_outline),
        onPressed: () => queue.add(info),
      );
    }
    return SizedBox.square(
      dimension: 24,
      child: CircularProgressIndicator(
        value: progress == 0 ? null : progress,
      ),
    );
  }

  /// Tombol pin ada di toolbar, jadi toolbar pasti sudah dibangun.
  void _jumpTo(int index) {
    final box = _toolbarKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    // Satu baris di atasnya supaya tidak tertutup tab yang menempel.
    final target = top + box.size.height + (index - 1) * _chapterHeight;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ComicRef comic = (sourceId: widget.sourceId, slug: widget.slug);
    final state = ref.watch(comicProvider(comic));
    return state.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const SkeletonList(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('$error', textAlign: TextAlign.center),
              ),
              if (error is ChallengeError) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final ok = await openChallengeVerification(
                      context,
                      url: error.url,
                      sourceName: widget.sourceId,
                    );
                    if (ok && mounted) ref.invalidate(comicProvider(comic));
                  },
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text('Verifikasi'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    error.url,
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_browser_rounded),
                  label: const Text('Buka di browser'),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                onPressed: () => ref.invalidate(comicProvider(comic)),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
      data: _content,
    );
  }

  Widget _content(ComicData data) {
    final detail = data.detail;
    // Dipantau di sini: pembangun daftar berjalan di luar build.
    _queued = ref.watch(downloadQueueProvider);
    _downloaded = {
      for (final d in ref.watch(downloadListProvider).value ?? const [])
        d.key,
    };
    final chapters = visibleChapters(
      data.chapters,
      query: _query,
      newestFirst: _newestFirst,
    );
    // Terbaru dulu, jadi bab pertama ada di akhir daftar.
    final first = data.chapters.lastOrNull;
    final last = ref.watch(lastReadProvider(_comic)).value;
    final progress = readingProgress(
      data.chapters,
      lastSlug: last?.chapterSlug,
      lastNumber: last?.chapterNumber,
    );
    final favorite = ref.watch(favoriteProvider(_comic)).value ?? false;
    final lastIndex = progress == null
        ? -1
        : chapters.indexWhere((c) => c.slug == progress.lastRead.slug);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Favorit',
            icon: Icon(favorite ? Icons.bookmark : Icons.bookmark_add_outlined),
            onPressed: () => _toggleFavorite(detail),
          ),
          IconButton(
            tooltip: 'Bagikan',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _share(detail),
          ),
        ],
      ),
      bottomNavigationBar:
          first == null ? null : _cta(progress?.lastRead, first),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(child: _header(data)),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                _actions(data, favorite),
                const SizedBox(height: 12),
                _progress(progress),
                const SizedBox(height: 12),
                _info(detail),
              ],
            ),
          ),
          PinnedHeaderSliver(
            child: ColoredBox(
              color: AppColors.background,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 0,
                      label: Text('Daftar Bab (${data.chapters.length})'),
                    ),
                    const ButtonSegment(value: 1, label: Text('Komentar')),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (v) => setState(() => _tab = v.first),
                ),
              ),
            ),
          ),
          if (_tab == 1)
            SliverToBoxAdapter(
              child: CommentsSection(
                comicKey: comicKey(widget.sourceId, widget.slug),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              key: const ValueKey('toolbar'),
              child: KeyedSubtree(
                key: _toolbarKey,
                child: _toolbar(data, lastIndex),
              ),
            ),
            SliverFixedExtentList.builder(
              itemExtent: _chapterHeight,
              itemCount: chapters.length,
              itemBuilder: (context, i) =>
                  _chapter(data, chapters[i], isLast: i == lastIndex),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }

  Widget _header(ComicData data) {
    final detail = data.detail;
    final cover = detail.cover;
    final rating = data.stats.rating;
    final followers = data.stats.followers;
    return Stack(
      children: [
        if (cover != null)
          Positioned.fill(
            child: ClipRect(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: CoverImage(sourceId: detail.sourceId, url: cover),
              ),
            ),
          ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99060A13), AppColors.background],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 170,
                    height: 240,
                    child: cover == null
                        ? const ColoredBox(
                            color: AppColors.card,
                            child: Icon(Icons.menu_book_rounded, size: 48),
                          )
                        : CoverImage(sourceId: detail.sourceId, url: cover),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                detail.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _pill(data.sourceName),
                  if (detail.type != null) _pill('📖 ${detail.type}'),
                  if (detail.status.isNotEmpty)
                    _pill('● ${_capitalize(detail.status)}'),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: _pill(
                  [
                    if (rating != null) '★ ${rating.toStringAsFixed(1)}',
                    if (followers != null) '👥 $followers',
                    '📖 ${data.chapters.length} Bab',
                  ].join('  •  '),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cardRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      );

  Widget _actions(ComicData data, bool favorite) {
    final detail = data.detail;
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: Card(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(icon, color: AppColors.accent),
                    const SizedBox(height: 4),
                    Text(label, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        action(
          favorite ? Icons.bookmark : Icons.bookmark_add_outlined,
          'Favorit',
          () => _toggleFavorite(detail),
        ),
        action(
          Icons.download_outlined,
          'Unduh',
          () => _pickDownloads(data),
        ),
        action(Icons.swap_horiz, 'Sumber', () => _otherSources(detail)),
        action(Icons.share_outlined, 'Bagikan', () => _share(detail)),
      ],
    );
  }

  Widget _progress(ReadingProgress? progress) => Card(
        child: ListTile(
          leading: ClipOval(
            child: Image.asset(
              'assets/images/risuumik_logo.jpg',
              width: 36,
              height: 36,
            ),
          ),
          title: const Text('Progres Membaca'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                progress == null
                    ? 'Belum mulai membaca'
                    : 'Terakhir: ${chapterLabel(progress.lastRead)} • '
                        'Sisa ${progress.remaining} bab',
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: (progress?.percent ?? 0) / 100,
                color: AppColors.accent,
              ),
            ],
          ),
          trailing: Text('${progress?.percent ?? 0}%'),
        ),
      );

  Widget _info(ComicDetail detail) {
    Widget person(String label, String? name) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              Text(name ?? '-'),
            ],
          ),
        );
    final long = detail.description.length > 200;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 4, height: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Informasi & Sinopsis',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                      text: '${detail.title}\n\n${detail.description}',
                    ));
                    if (mounted) _toast(context, 'Judul dan sinopsis disalin');
                  },
                  child: const Text('Salin'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                person('AUTHOR', detail.author),
                person('ARTIST', detail.artist),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final g in detail.genres) _pill(g)],
            ),
            const SizedBox(height: 8),
            Text(
              detail.description.isEmpty
                  ? 'Belum ada sinopsis.'
                  : detail.description,
              maxLines: _expanded ? null : 4,
              overflow: _expanded ? null : TextOverflow.ellipsis,
            ),
            if (long)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Tutup ^' : 'Baca selengkapnya v'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(ComicData data, int lastIndex) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: _query,
                decoration: const InputDecoration(
                  hintText: 'Cari chapter...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            IconButton(
              tooltip: _newestFirst ? 'Terbaru dulu' : 'Terlama dulu',
              icon: const Icon(Icons.swap_vert),
              onPressed: () => setState(() => _newestFirst = !_newestFirst),
            ),
            IconButton(
              tooltip: 'Ke terakhir dibaca',
              icon: const Icon(Icons.push_pin_outlined),
              onPressed: lastIndex < 0 ? null : () => _jumpTo(lastIndex),
            ),
            IconButton(
              tooltip: 'Unduh massal',
              icon: const Icon(Icons.download, color: AppColors.primary),
              onPressed: () => _pickDownloads(data),
            ),
          ],
        ),
      );

  Widget _chapter(
    ComicData data,
    ComicChapter chapter, {
    required bool isLast,
  }) {
    final date = chapter.date?.toLocal();
    final label = chapterLabel(chapter);
    final dateText = date == null
        ? null
        : '${date.day} ${_months[date.month - 1]} ${date.year}';
    return ListTile(
      key: ValueKey(chapter.slug),
      selected: isLast,
      selectedTileColor: const Color(0x2238BDF8),
      shape: isLast
          ? const Border.fromBorderSide(BorderSide(color: AppColors.accent))
          : null,
      leading: Icon(
        isLast ? Icons.play_arrow : Icons.circle,
        size: isLast ? 24 : 10,
        color: AppColors.accent,
      ),
      title: Text(
        chapter.title == label ? label : '$label: ${chapter.title}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: isLast
          ? const Text('TERAKHIR DIBACA')
          : (dateText == null ? null : Text(dateText)),
      trailing: _downloadStatus(data, chapter),
      onTap: () => _read(chapter),
    );
  }

  Widget _cta(ComicChapter? last, ComicChapter first) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: () => _read(last ?? first),
            icon: const Icon(Icons.play_arrow),
            label: Text(
              last == null
                  ? 'Mulai Membaca • ${chapterLabel(first)}'
                  : 'Lanjut Membaca • ${chapterLabel(last)}',
            ),
          ),
        ),
      );
}
