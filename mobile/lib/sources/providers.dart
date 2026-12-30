import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adapters/configurable_html_adapter.dart';
import 'adapters/kiryuu_adapter.dart';
import 'adapters/mangadex_adapter.dart';
import 'adapters/shinigami_adapter.dart';
import 'config/config_importer.dart';
import 'config/source_config.dart';
import 'config/source_store.dart';
import 'net/doh_resolver.dart';
import 'net/source_cookie_jar.dart';
import 'net/source_http.dart';
import 'source_adapter.dart';
import 'source_manager.dart';

final sourceStoreProvider = Provider<SourceStore>((ref) => FileSourceStore());

class DohModeController extends Notifier<DohMode> {
  @override
  DohMode build() {
    _hydrate();
    return DohMode.cloudflare;
  }

  Future<void> _hydrate() async {
    final saved = await ref.read(sourceStoreProvider).dohMode();
    if (ref.mounted) state = saved;
  }

  Future<void> select(DohMode mode) async {
    state = mode;
    await ref.read(sourceStoreProvider).setDohMode(mode);
  }
}

final dohModeProvider =
    NotifierProvider<DohModeController, DohMode>(DohModeController.new);

final dohResolverProvider = Provider<DohResolver>(
  (ref) => DohResolver(mode: () => ref.read(dohModeProvider)),
);

final sourceCookieJarProvider = Provider<SourceCookieJar>(
  (ref) => SourceCookieJar(),
);

final sourceHttpProvider = Provider<SourceHttp>(
  (ref) => DioSourceHttp(
    ref.watch(dohResolverProvider),
    cookieJar: ref.watch(sourceCookieJarProvider),
  ),
);

final configImporterProvider = Provider<ConfigImporter>(
  (ref) => ConfigImporter(ref.watch(sourceHttpProvider)),
);

class InstalledSourcesController extends AsyncNotifier<List<SourceConfig>> {
  @override
  Future<List<SourceConfig>> build() => ref.watch(sourceStoreProvider).load();

  Future<void> save(SourceConfig config) async {
    await ref.read(sourceStoreProvider).save(config);
    ref.invalidateSelf();
    await future;
  }

  Future<void> remove(String id) async {
    await ref.read(sourceStoreProvider).remove(id);
    ref.invalidateSelf();
    await future;
  }
}

final installedSourcesProvider =
    AsyncNotifierProvider<InstalledSourcesController, List<SourceConfig>>(
  InstalledSourcesController.new,
);

class DisabledSourceIdsController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() =>
      ref.watch(sourceStoreProvider).disabledIds();

  Future<void> setEnabled(String id, bool on) async {
    await ref.read(sourceStoreProvider).setEnabled(id, on);
    final current = Set<String>.from(state.value ?? const <String>{});
    if (on) {
      current.remove(id);
    } else {
      current.add(id);
    }
    state = AsyncData(current);
  }
}

final disabledSourceIdsProvider =
    AsyncNotifierProvider<DisabledSourceIdsController, Set<String>>(
  DisabledSourceIdsController.new,
);

final mangaDexAdapterProvider = Provider<MangaDexAdapter>(
  (ref) => MangaDexAdapter(ref.watch(sourceHttpProvider)),
);

final kiryuuAdapterProvider = Provider<KiryuuAdapter>(
  (ref) => KiryuuAdapter(
    SourceConfig.parse(kKiryuuConfigJson),
    ref.watch(sourceHttpProvider),
  ),
);

final shinigamiAdapterProvider = Provider<ShinigamiAdapter>(
  (ref) => ShinigamiAdapter(ref.watch(sourceHttpProvider)),
);

final allAdaptersProvider = Provider<List<ComicSourceAdapter>>((ref) {
  final http = ref.watch(sourceHttpProvider);
  final mangadex = ref.watch(mangaDexAdapterProvider);
  final kiryuu = ref.watch(kiryuuAdapterProvider);
  final shinigami = ref.watch(shinigamiAdapterProvider);
  final installed = ref.watch(installedSourcesProvider).value ?? const [];
  final hasCustomKiryuu = installed.any((cfg) => cfg.id == 'kiryuu');
  return [
    mangadex,
    if (!hasCustomKiryuu) kiryuu,
    shinigami,
    for (final cfg in installed)
      cfg.id == 'kiryuu'
          ? KiryuuAdapter(cfg, http)
          : ConfigurableHtmlAdapter(cfg, http),
  ];
});

final activeAdaptersProvider = Provider<List<ComicSourceAdapter>>((ref) {
  final all = ref.watch(allAdaptersProvider);
  final disabled = ref.watch(disabledSourceIdsProvider).value ?? const {};
  return [for (final a in all) if (!disabled.contains(a.id)) a];
});

final sourceManagerProvider = Provider<SourceManagerService>(
  (ref) => SourceManagerService(() => ref.read(activeAdaptersProvider)),
);
