import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/adapters/mangadex_adapter.dart';
import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_error.dart';
import '../../sources/ui/challenge_webview_screen.dart';
import '../../sources/ui/source_image.dart';
import '../auth/providers.dart';
import 'chapter_list.dart';
import 'comic_repository.dart';
import 'comments_section.dart';
import 'downloads.dart';
import 'presence.dart';
import 'providers.dart';
import 'reader_settings.dart';

enum ReaderMode { webtoon, leftToRight, rightToLeft }

const _modeLabels = {
  ReaderMode.webtoon: 'Gulir vertikal (Webtoon)',
  ReaderMode.leftToRight: 'Halaman kiri ke kanan',
  ReaderMode.rightToLeft: 'Halaman kanan ke kiri (Manga)',
};

typedef PagesRef = ({String sourceId, String chapterSlug, bool saver});

final pagesProvider =
    FutureProvider.autoDispose.family<List<ComicPage>, PagesRef>(
  (ref, chapter) async {
    final saved = await ref
        .watch(downloadStoreProvider)
        .pages(chapter.sourceId, chapter.chapterSlug);
    if (saved != null) return saved;
    final adapter = ref
        .watch(allAdaptersProvider)
        .where((a) => a.id == chapter.sourceId)
        .firstOrNull;
    if (adapter == null) {
      throw const ParseError('Sumber komik ini tidak tersedia.');
    }
    if (adapter is MangaDexAdapter) {
      return adapter.getChapterPages(
        chapter.chapterSlug,
        saver: chapter.saver,
      );
    }
    return adapter.getChapterPages(chapter.chapterSlug);
  },
  retry: (retryCount, error) => null,
);

final _resumeProvider =
    FutureProvider.autoDispose.family<int, ({ComicRef comic, String chapter})>(
  (ref, at) async {
    final userId = await ref.watch(userIdProvider.future);
    if (userId == null) return 0;
    try {
      return await ref.watch(comicRepositoryProvider).lastPage(
            userId,
            at.comic.sourceId,
            at.comic.slug,
            at.chapter,
          );
    } on Object {
      return 0;
    }
  },
);

String readerPath(String sourceId, String slug, String chapterSlug) =>
    '/baca/$sourceId/${Uri.encodeComponent(slug)}'
    '/${Uri.encodeComponent(chapterSlug)}';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.sourceId,
    required this.slug,
    required this.chapterSlug,
  });

  final String sourceId;
  final String slug;
  final String chapterSlug;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<ReaderScreen> {
  /// Reader baru dibuka sebelum yang lama dibuang saat pindah chapter.
  static var _openReaders = 0;
  int? _battery;
  Timer? _batteryTimer;
  late final ReadingPresence _presence;
  late final AppLifecycleListener _lifecycle;
  var _awarded = false;
  final _items = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  late final ProviderContainer _container;
  PageController? _pageController;
  ReaderMode? _mode;
  Timer? _saveTimer;
  VoidCallback? _pendingSave;
  var _page = 0;
  var _total = 0;
  var _hud = true;
  var _zoomed = false;
  final _offset = ScrollOffsetController();
  Timer? _autoTimer;
  var _speed = 2.0;
  var _resumed = false;
  var _locked = false;
  int? _pin;

  String get _pinKey =>
      'pin:${widget.sourceId}:${widget.slug}:${widget.chapterSlug}';

  ComicRef get _comic => (sourceId: widget.sourceId, slug: widget.slug);

  @override
  void initState() {
    super.initState();
    _positions.itemPositions.addListener(_onScroll);
    _loadPin();
    _openReaders++;
    final presence = ref.read(readingPresenceProvider);
    _presence = presence..enter();
    _lifecycle = AppLifecycleListener(
      onHide: () => presence.setForeground(false),
      onShow: () => presence.setForeground(true),
    );
    _readBattery();
    _batteryTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _readBattery(),
    );
  }

  Future<void> _readBattery() async {
    final level = await batteryLevel();
    if (mounted && level != _battery) setState(() => _battery = level);
  }

  Future<void> _loadPin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _pin = prefs.getInt(_pinKey));
    } on Object {
      // Pin hanya pelengkap.
    }
  }

  Future<void> _togglePin() async {
    final pin = _pin == _page ? null : _page;
    setState(() => _pin = pin);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(pin == null
          ? 'Pin dihapus'
          : 'Halaman ${pin + 1} dipin. Tekan lama ikon pin untuk kembali.'),
    ));
    final prefs = await SharedPreferences.getInstance();
    if (pin == null) {
      await prefs.remove(_pinKey);
    } else {
      await prefs.setInt(_pinKey, pin);
    }
  }

  Future<void> _toggleLock() async {
    final portrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    setState(() => _locked = !_locked);
    await SystemChrome.setPreferredOrientations(!_locked
        ? const []
        : portrait
            ? const [DeviceOrientation.portraitUp]
            : const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]);
  }

  void _stopAuto() {
    _autoTimer?.cancel();
    if (mounted) setState(() => _autoTimer = null);
  }

  /// Webtoon menggulir halus; mode halaman membalik tiap beberapa detik.
  void _startAuto() {
    _autoTimer?.cancel();
    final webtoon = _mode == ReaderMode.webtoon;
    final interval = webtoon
        ? const Duration(milliseconds: 100)
        : Duration(seconds: 8 - _speed.round());
    setState(() {
      _autoTimer = Timer.periodic(interval, (_) {
        if (webtoon) {
          if (!_items.isAttached) return;
          _offset.animateScroll(
            offset: _speed * 8,
            duration: interval,
          );
        } else if (_page < _total - 1) {
          _pageController?.nextPage(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
          );
        } else {
          _stopAuto();
        }
      });
    });
  }

  void _showComments(ComicChapter chapter) {
    _stopAuto();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheet).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(sheet).height * 0.6,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 16),
            child: CommentsSection(
              comicKey: comicKey(widget.sourceId, widget.slug),
              chapter: chapter.number,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onScroll);
    _saveTimer?.cancel();
    _autoTimer?.cancel();
    _batteryTimer?.cancel();
    _lifecycle.dispose();
    _presence.exit();
    if (--_openReaders == 0) setKeepScreenOn(false);
    if (_locked) SystemChrome.setPreferredOrientations(const []);
    // Ditunda: provider tidak boleh diubah saat pohon widget dibongkar.
    final save = _pendingSave;
    if (save != null) scheduleMicrotask(save);
    _pageController?.dispose();
    super.dispose();
  }

  void _onScroll() {
    final visible = _positions.itemPositions.value;
    if (visible.isEmpty || _mode != ReaderMode.webtoon) return;
    final atEnd = visible.any(
      (p) => p.index == _total - 1 && p.itemTrailingEdge <= 1.01,
    );
    var page = _total - 1;
    if (!atEnd) {
      final started = visible.where((p) => p.itemLeadingEdge < 0.5);
      if (started.isEmpty) return;
      page = started.map((p) => p.index).reduce((a, b) => a > b ? a : b);
    }
    _setPage(page);
  }

  void _setPage(int page) {
    if (page == _page || !mounted) return;
    setState(() => _page = page);
    _scheduleSave();
    // Geser slider tidak lewat sini, jadi tidak memberi EXP.
    if (page == _total - 1) _awardExp();
  }

  /// Sekali per chapter; jeda, duplikat, dan batas harian dijaga server.
  Future<void> _awardExp() async {
    final userId = ref.read(userIdProvider).value;
    if (_awarded || userId == null) return;
    _awarded = true;
    final container = _container;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final awarded = await ref.read(comicRepositoryProvider).awardExp(
            widget.sourceId,
            widget.slug,
            widget.chapterSlug,
          );
      if (!awarded) return;
      container.invalidate(profileProvider(userId));
      messenger.showSnackBar(const SnackBar(content: Text('+20 EXP')));
    } on Object {
      // EXP tidak boleh mengganggu membaca.
      _awarded = false;
    }
  }

  /// Simpan riwayat (khusus user login) 1 detik setelah halaman berhenti.
  void _scheduleSave() {
    final userId = ref.read(userIdProvider).value;
    final data = ref.read(comicProvider(_comic)).value;
    final chapter = data?.chapters
        .where((c) => c.slug == widget.chapterSlug)
        .firstOrNull;
    if (userId == null || data == null || chapter == null) return;
    final repository = ref.read(comicRepositoryProvider);
    final page = _page;
    final total = _total;
    final comic = _comic;
    _saveTimer?.cancel();
    _pendingSave = () {
      _pendingSave = null;
      unawaited(() async {
        try {
          await repository.saveProgress(
            userId,
            data.detail,
            chapter,
            page: page,
            totalPages: total,
          );
          _container.invalidate(lastReadProvider(comic));
          _container.invalidate(historyProvider);
        } on Object {
          // Riwayat tidak boleh mengganggu membaca.
        }
      }());
    };
    _saveTimer = Timer(const Duration(seconds: 1), () => _pendingSave?.call());
  }

  void _openChapter(ComicChapter chapter) => context.pushReplacement(
        readerPath(widget.sourceId, widget.slug, chapter.slug),
      );

  void _seek(int page) {
    setState(() => _page = page);
    if (_mode == ReaderMode.webtoon) {
      if (_items.isAttached) _items.jumpTo(index: page);
    } else {
      _pageController?.jumpToPage(page);
    }
    _scheduleSave();
  }

  void _setMode(ReaderMode mode) {
    _stopAuto();
    final old = _pageController;
    setState(() {
      _mode = mode;
      _zoomed = false;
      _pageController = null;
    });
    // Controller lama dibuang setelah PageView lama lepas.
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(comicProvider(_comic)).value;
    final settings = ref.watch(readerSettingsProvider);
    setKeepScreenOn(settings.keepScreenOn);
    final PagesRef key = (
      sourceId: widget.sourceId,
      chapterSlug: widget.chapterSlug,
      saver: settings.dataSaver,
    );
    // Manga Jepang dibaca kanan ke kiri, lainnya vertikal.
    if (data != null) {
      _mode ??= data.detail.type == 'Manga'
          ? ReaderMode.rightToLeft
          : ReaderMode.webtoon;
    }
    var pages = ref.watch(pagesProvider(key));
    // Tunggu halaman terakhir dibaca sebelum menampilkan daftar.
    final resume = ref.watch(
      _resumeProvider((comic: _comic, chapter: widget.chapterSlug)),
    );
    if (!_resumed) {
      final saved = resume.value;
      if (saved == null) {
        pages = const AsyncValue.loading();
      } else {
        _page = saved;
        _resumed = true;
      }
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: pages.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Skeleton(width: double.infinity, height: double.infinity),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$error', textAlign: TextAlign.center),
                      const SizedBox(height: 12),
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
                            if (ok && mounted) {
                              ref.invalidate(pagesProvider(key));
                            }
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
                      TextButton(
                        onPressed: () => ref.invalidate(pagesProvider(key)),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (list) {
                _total = list.length;
                // Sumber bisa mengubah jumlah halaman.
                if (_page >= _total) _page = 0;
                if (list.isEmpty) {
                  return const Center(child: Text('Chapter ini kosong.'));
                }
                return GestureDetector(
                  onTap: () {
                    if (_autoTimer != null) _stopAuto();
                    setState(() => _hud = !_hud);
                  },
                  child: _reader(list),
                );
              },
            ),
          ),
          if (settings.dim > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: settings.dim),
                ),
              ),
            ),
          if (_hud || pages.value == null) _topBar(data),
          if (_hud && data != null) _bottomBar(data),
          if (_hud && data != null) _sideBar(data),
        ],
      ),
    );
  }

  Widget _reader(List<ComicPage> pages) {
    final mode = _mode ?? ReaderMode.webtoon;
    if (mode == ReaderMode.webtoon) {
      return ScrollablePositionedList.builder(
        itemCount: pages.length,
        initialScrollIndex: _page,
        itemScrollController: _items,
        itemPositionsListener: _positions,
        scrollOffsetController: _offset,
        // Muat lebih awal kira-kira 3 layar ke depan.
        minCacheExtent: MediaQuery.sizeOf(context).height * 3,
        itemBuilder: (context, i) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 300),
          child: SourceImage(
            url: pages[i].url,
            headers: pages[i].headers,
            fit: BoxFit.fitWidth,
          ),
        ),
      );
    }
    return PageView.builder(
      controller: _pageController ??= PageController(initialPage: _page),
      reverse: mode == ReaderMode.rightToLeft,
      allowImplicitScrolling: true,
      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
      onPageChanged: (page) {
        _zoomed = false;
        _setPage(page);
      },
      itemCount: pages.length,
      itemBuilder: (context, i) => _ZoomPage(
        page: pages[i],
        onZoom: (zoomed) {
          if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
        },
      ),
    );
  }

  Widget _topBar(ComicData? data) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: AppBar(
          backgroundColor: const Color(0xDD0D1526),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data?.detail.title ?? '',
                style: const TextStyle(fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
              if (_total > 0)
                Text(
                  [
                    'Halaman ${_page + 1} / $_total',
                    if (_battery != null) 'Baterai $_battery%',
                    if (widget.sourceId == 'mangadex')
                      ref.watch(readerSettingsProvider).dataSaver
                          ? 'Hemat Data'
                          : 'ULTRA HD',
                  ].join(' • '),
                  style: const TextStyle(fontSize: 12),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Pengaturan baca',
              icon: const Icon(Icons.tune),
              onPressed: _showSettings,
            ),
          ],
        ),
      );

  void _showSettings() {
    _stopAuto();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Consumer(
        builder: (_, ref, _) {
          final settings = ref.watch(readerSettingsProvider);
          final notifier = ref.read(readerSettingsProvider.notifier);
          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in _modeLabels.entries)
                    ListTile(
                      title: Text(entry.value),
                      trailing:
                          entry.key == _mode ? const Icon(Icons.check) : null,
                      onTap: () {
                        Navigator.pop(sheet);
                        _setMode(entry.key);
                      },
                    ),
                  if (widget.sourceId == 'mangadex')
                    SwitchListTile(
                      title: const Text('Hemat Data'),
                      value: settings.dataSaver,
                      onChanged: (v) =>
                          notifier.save(settings.copyWith(dataSaver: v)),
                    ),
                  SwitchListTile(
                    title: const Text('Layar tetap menyala'),
                    value: settings.keepScreenOn,
                    onChanged: (v) =>
                        notifier.save(settings.copyWith(keepScreenOn: v)),
                  ),
                  ListTile(
                    title: const Text('Redupkan layar'),
                    subtitle: Slider(
                      value: settings.dim,
                      max: 0.7,
                      onChanged: (v) =>
                          notifier.save(settings.copyWith(dim: v)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sideBar(ComicData data) {
    final chapter = data.chapters
        .where((c) => c.slug == widget.chapterSlug)
        .firstOrNull;
    return Positioned(
      right: 8,
      top: 0,
      bottom: 0,
      child: Center(
        child: Material(
          color: const Color(0xDD0D1526),
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Kunci orientasi',
                icon: Icon(_locked ? Icons.lock : Icons.lock_open),
                onPressed: _toggleLock,
              ),
              IconButton(
                tooltip: 'Komentar chapter',
                icon: const Icon(Icons.chat_bubble_outline),
                // Tanpa nomor, komentar akan tercampur ke tingkat seri.
                onPressed: chapter?.number == null
                    ? null
                    : () => _showComments(chapter!),
              ),
              GestureDetector(
                onLongPress: _pin == null || _pin! >= _total
                    ? null
                    : () => _seek(_pin!),
                child: IconButton(
                  icon: Icon(
                    _pin == _page ? Icons.push_pin : Icons.push_pin_outlined,
                  ),
                  onPressed: _togglePin,
                ),
              ),
              IconButton(
                tooltip: 'Auto-scroll',
                icon: Icon(
                  _autoTimer == null ? Icons.play_circle : Icons.pause_circle,
                ),
                onPressed: _autoTimer == null ? _startAuto : _stopAuto,
              ),
              if (_autoTimer != null)
                RotatedBox(
                  quarterTurns: 3,
                  child: SizedBox(
                    width: 120,
                    child: Slider(
                      value: _speed,
                      min: 1,
                      max: 5,
                      divisions: 4,
                      onChanged: (v) {
                        _speed = v;
                        _startAuto();
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(ComicData data) {
    final chapters = data.chapters;
    final at = chapters.indexWhere((c) => c.slug == widget.chapterSlug);
    // Daftar terbaru dulu: bab berikutnya ada sebelum posisi ini.
    final next = at > 0 ? chapters[at - 1] : null;
    final previous =
        at >= 0 && at < chapters.length - 1 ? chapters[at + 1] : null;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: const Color(0xDD0D1526),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_total > 1)
                Slider(
                  value: _page.clamp(0, _total - 1).toDouble(),
                  max: (_total - 1).toDouble(),
                  divisions: _total - 1,
                  label: '${_page + 1}',
                  activeColor: const Color(0xFF38BDF8),
                  onChanged: (v) => _seek(v.round()),
                ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Chapter sebelumnya',
                    icon: const Icon(Icons.skip_previous),
                    onPressed: previous == null
                        ? null
                        : () => _openChapter(previous),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => _pickChapter(chapters),
                      child: Text(
                        at < 0
                            ? 'Pilih Chapter'
                            : '${chapterLabel(chapters[at])} • Pilih Chapter',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Chapter berikutnya',
                    icon: const Icon(Icons.skip_next),
                    onPressed: next == null ? null : () => _openChapter(next),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickChapter(List<ComicChapter> chapters) async {
    final picked = await showModalBottomSheet<ComicChapter>(
      context: context,
      builder: (sheet) => ListView.builder(
        itemCount: chapters.length,
        itemBuilder: (_, i) => ListTile(
          selected: chapters[i].slug == widget.chapterSlug,
          title: Text(chapterLabel(chapters[i])),
          onTap: () => Navigator.pop(sheet, chapters[i]),
        ),
      ),
    );
    if (picked != null && mounted && picked.slug != widget.chapterSlug) {
      _openChapter(picked);
    }
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({required this.page, required this.onZoom});

  final ComicPage page;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transform,
      maxScale: 4,
      onInteractionEnd: (_) =>
          widget.onZoom(_transform.value.getMaxScaleOnAxis() > 1.01),
      child: SourceImage(
        url: widget.page.url,
        headers: widget.page.headers,
        fit: BoxFit.contain,
      ),
    );
  }
}
