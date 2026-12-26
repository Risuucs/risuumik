import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../models.dart';
import '../net/doh_resolver.dart';
import '../providers.dart';
import '../source_adapter.dart';
import '../source_error.dart';
import 'cover_image.dart';
import 'source_image.dart';

class SourceTestScreen extends ConsumerStatefulWidget {
  const SourceTestScreen({super.key, this.sourceId});

  /// null = mode cari lintas sumber.
  final String? sourceId;

  @override
  ConsumerState<SourceTestScreen> createState() => _SourceTestScreenState();
}

class _SourceTestScreenState extends ConsumerState<SourceTestScreen> {
  final _queryCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  Uri? _challengeUrl;
  String? _dnsLabel;
  List<ComicSummary> _items = const [];
  List<ComicChapter> _chapters = const [];
  List<ComicPage> _pages = const [];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  ComicSourceAdapter? _adapter() {
    final id = widget.sourceId;
    if (id == null) return null;
    for (final a in ref.read(allAdaptersProvider)) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> _updateDnsLabel(Uri url) async {
    try {
      final res = await ref.read(dohResolverProvider).resolve(url.host);
      if (!mounted) return;
      setState(() {
        _dnsLabel = res.used == DnsUsed.doh ? 'DNS: DoH' : 'DNS: sistem';
      });
    } on SourceError {
      // Label DNS bersifat informasi tambahan.
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
      _challengeUrl = null;
    });
    try {
      await action();
    } on ChallengeError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _challengeUrl = e.url;
      });
    } on SourceError catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadList(Future<ComicList> Function(ComicSourceAdapter) fn) {
    final adapter = _adapter();
    if (adapter == null) return Future.value();
    return _run(() async {
      await _updateDnsLabel(adapter.baseUrl);
      final list = await fn(adapter);
      if (!mounted) return;
      setState(() {
        _items = list.items;
        _chapters = const [];
        _pages = const [];
      });
    });
  }

  Future<void> _searchAll() {
    return _run(() async {
      final res = await ref.read(sourceManagerProvider).search(_queryCtrl.text);
      if (!mounted) return;
      setState(() {
        _items = [for (final g in res.groups) ...g.entries];
        _chapters = const [];
        _pages = const [];
        if (res.failures.isNotEmpty) {
          _error = res.failures.entries
              .map((e) => '${e.key}: ${e.value.message}')
              .join('\n');
        }
      });
    });
  }

  Future<void> _openComic(ComicSummary comic) {
    ComicSourceAdapter? adapter = _adapter();
    adapter ??= ref
        .read(allAdaptersProvider)
        .where((a) => a.id == comic.sourceId)
        .firstOrNull;
    if (adapter == null) return Future.value();
    final target = adapter;
    return _run(() async {
      final chapters = await target.getChapters(comic.slug);
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _pages = const [];
      });
    });
  }

  Future<void> _openChapter(ComicChapter ch) {
    final adapter = _adapter();
    if (adapter == null) return Future.value();
    return _run(() async {
      final pages = await adapter.getChapterPages(ch.slug);
      if (!mounted) return;
      setState(() => _pages = pages);
    });
  }

  @override
  Widget build(BuildContext context) {
    final adapter = _adapter();
    final isCrossSearch = widget.sourceId == null;
    final title = isCrossSearch
        ? 'Cari Lintas Sumber'
        : 'Uji: ${adapter?.name ?? widget.sourceId}';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_dnsLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _dnsLabel!,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
          if (widget.sourceId == 'mangadex')
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Sumber: MangaDex (kredit untuk grup penerjemah masing-masing).',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _queryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cari judul',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _loading
                    ? null
                    : () => isCrossSearch
                        ? _searchAll()
                        : _loadList((a) => a.searchComics(_queryCtrl.text)),
                child: const Text('Cari'),
              ),
            ],
          ),
          if (!isCrossSearch) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed:
                      _loading ? null : () => _loadList((a) => a.getLatestUpdates()),
                  child: const Text('Terbaru'),
                ),
                OutlinedButton(
                  onPressed:
                      _loading ? null : () => _loadList((a) => a.getPopular()),
                  child: const Text('Populer'),
                ),
              ],
            ),
          ],
          if (_loading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_challengeUrl != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('buka-browser'),
              onPressed: () => launchUrl(
                _challengeUrl!,
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_browser),
              label: const Text('Buka di browser'),
            ),
          ],
          if (_pages.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Jumlah halaman: ${_pages.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: SourceImage(
                url: _pages.first.url,
                headers: _pages.first.headers,
              ),
            ),
          ],
          if (_chapters.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Chapter (${_chapters.length})',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final ch in _chapters.take(20))
              ListTile(
                title: Text(ch.title),
                subtitle: ch.scanlationGroup == null
                    ? null
                    : Text(ch.scanlationGroup!),
                onTap: isCrossSearch ? null : () => _openChapter(ch),
              ),
          ],
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.65,
              ),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return InkWell(
                  onTap: () => _openComic(item),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: item.cover == null
                            ? const ColoredBox(color: AppColors.card)
                            : CoverImage(
                                sourceId: item.sourceId,
                                url: item.cover!,
                              ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
