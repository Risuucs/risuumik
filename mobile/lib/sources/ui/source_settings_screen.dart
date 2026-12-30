import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../adapters/kiryuu_adapter.dart';
import '../adapters/shinigami_adapter.dart';
import '../net/doh_resolver.dart';
import '../providers.dart';

class SourceSettingsScreen extends ConsumerWidget {
  const SourceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dohMode = ref.watch(dohModeProvider);
    final installed = ref.watch(installedSourcesProvider);
    final disabled = ref.watch(disabledSourceIdsProvider).value ?? const {};
    final mangadexOn = !disabled.contains('mangadex');
    final kiryuuOn = !disabled.contains('kiryuu');
    final shinigamiOn = !disabled.contains('shinigami');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sumber Komik'),
        actions: [
          IconButton(
            key: const Key('cari-semua'),
            tooltip: 'Cari lintas sumber',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/pengaturan/sumber/cari'),
          ),
          IconButton(
            key: const Key('impor'),
            tooltip: 'Impor sumber JSON',
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/pengaturan/sumber/impor'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'DNS-over-HTTPS (DoH)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SegmentedButton<DohMode>(
            key: const Key('doh'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: DohMode.cloudflare,
                label: Text('Cloudflare'),
              ),
              ButtonSegment(
                value: DohMode.google,
                label: Text('Google'),
              ),
              ButtonSegment(
                value: DohMode.off,
                label: Text('Mati'),
              ),
            ],
            selected: {dohMode},
            onSelectionChanged: (values) {
              ref.read(dohModeProvider.notifier).select(values.first);
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Sumber Bawaan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('MangaDex'),
              subtitle: const Text('API resmi • id/en'),
              onTap: () => context.push('/pengaturan/sumber/uji/mangadex'),
              trailing: Switch(
                key: const Key('saklar-mangadex'),
                value: mangadexOn,
                onChanged: (on) => ref
                    .read(disabledSourceIdsProvider.notifier)
                    .setEnabled('mangadex', on),
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Kiryuu'),
              subtitle: const Text('v8.kiryuu.to • id'),
              onTap: () => context.push('/pengaturan/sumber/uji/kiryuu'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Portal info domain Kiryuu',
                    icon: const Icon(Icons.open_in_new_rounded, size: 20),
                    onPressed: () => launchUrl(
                      Uri.parse(kKiryuuPortalUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  Switch(
                    key: const Key('saklar-kiryuu'),
                    value: kiryuuOn,
                    onChanged: (on) => ref
                        .read(disabledSourceIdsProvider.notifier)
                        .setEnabled('kiryuu', on),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Shinigami'),
              subtitle: const Text('s2.shinigami.mx • id'),
              onTap: () => context.push('/pengaturan/sumber/uji/shinigami'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Portal info domain Shinigami',
                    icon: const Icon(Icons.open_in_new_rounded, size: 20),
                    onPressed: () => launchUrl(
                      Uri.parse(kShinigamiPortalUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  Switch(
                    key: const Key('saklar-shinigami'),
                    value: shinigamiOn,
                    onChanged: (on) => ref
                        .read(disabledSourceIdsProvider.notifier)
                        .setEnabled('shinigami', on),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Sumber Tambahan (JSON)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          installed.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Gagal memuat daftar sumber: $e'),
            data: (sources) {
              if (sources.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Belum ada sumber tambahan. Ketuk tombol + di atas '
                      'untuk mengimpor berkas atau tautan JSON.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final cfg in sources)
                    Card(
                      child: ListTile(
                        title: Text(cfg.name),
                        subtitle: Text(
                          '${cfg.mirrors.first.host} • v${cfg.version}',
                        ),
                        onTap: () =>
                            context.push('/pengaturan/sumber/uji/${cfg.id}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              key: Key('saklar-${cfg.id}'),
                              value: !disabled.contains(cfg.id),
                              onChanged: (on) => ref
                                  .read(disabledSourceIdsProvider.notifier)
                                  .setEnabled(cfg.id, on),
                            ),
                            IconButton(
                              key: Key('hapus-${cfg.id}'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => ref
                                  .read(installedSourcesProvider.notifier)
                                  .remove(cfg.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
