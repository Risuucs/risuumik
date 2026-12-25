import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_version.dart';
import '../../core/theme.dart';
import '../../sources/models.dart';
import '../../sources/ui/source_image.dart';
import 'chapter_list.dart';
import 'providers.dart';

const _coverHeaders = {'User-Agent': 'RisuuMik/$kAppVersion'};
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

  @override
  Widget build(BuildContext context) {
    final ComicRef comic = (sourceId: widget.sourceId, slug: widget.slug);
    final state = ref.watch(comicProvider(comic));
    return state.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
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
    final chapters = visibleChapters(
      data.chapters,
      query: _query,
      newestFirst: _newestFirst,
    );
    // Terbaru dulu, jadi bab pertama ada di akhir daftar.
    final first = data.chapters.lastOrNull;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Favorit',
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: () => _toast(context, 'Favorit segera hadir'),
          ),
          IconButton(
            tooltip: 'Bagikan',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _toast(context, 'Bagikan segera hadir'),
          ),
        ],
      ),
      bottomNavigationBar: first == null ? null : _cta(first),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(data)),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                _actions(),
                const SizedBox(height: 12),
                _progress(),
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
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Komentar segera hadir')),
              ),
            )
          else ...[
            SliverToBoxAdapter(child: _toolbar()),
            SliverList.builder(
              itemCount: chapters.length,
              itemBuilder: (context, i) => _chapter(chapters[i]),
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
                child: SourceImage(url: cover, headers: _coverHeaders),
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
                        : SourceImage(url: cover, headers: _coverHeaders),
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

  Widget _actions() {
    Widget action(IconData icon, String label) => Expanded(
          child: Card(
            child: InkWell(
              onTap: () => _toast(context, '$label segera hadir'),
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
        action(Icons.bookmark_add_outlined, 'Favorit'),
        action(Icons.download_outlined, 'Unduh'),
        action(Icons.swap_horiz, 'Sumber'),
        action(Icons.share_outlined, 'Bagikan'),
      ],
    );
  }

  Widget _progress() => Card(
        child: ListTile(
          leading: ClipOval(
            child: Image.asset(
              'assets/images/risuumik_logo.jpg',
              width: 36,
              height: 36,
            ),
          ),
          title: const Text('Progres Membaca'),
          subtitle: const Text('Belum mulai membaca'),
          trailing: const Text('0%'),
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

  Widget _toolbar() => Padding(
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
          ],
        ),
      );

  Widget _chapter(ComicChapter chapter) {
    final date = chapter.date?.toLocal();
    final label = chapterLabel(chapter);
    return ListTile(
      key: ValueKey(chapter.slug),
      leading: const Icon(Icons.circle, size: 10, color: AppColors.accent),
      title: Text(
        chapter.title == label ? label : '$label: ${chapter.title}',
      ),
      subtitle: date == null
          ? null
          : Text('${date.day} ${_months[date.month - 1]} ${date.year}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _toast(context, 'Reader segera hadir'),
    );
  }

  Widget _cta(ComicChapter first) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: () => _toast(context, 'Reader segera hadir'),
            icon: const Icon(Icons.play_arrow),
            label: Text('Mulai Membaca • ${chapterLabel(first)}'),
          ),
        ),
      );
}
