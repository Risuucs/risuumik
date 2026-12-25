import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../config/source_config.dart';
import '../providers.dart';
import '../source_error.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key, this.initialUrl});

  final String? initialUrl;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  late final TextEditingController _urlCtrl;
  final _pasteCtrl = TextEditingController();

  SourceConfig? _preview;
  String? _error;
  Uri? _challengeUrl;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialUrl?.trim() ?? '';
    final parsed = initial.isEmpty ? null : Uri.tryParse(initial);
    if (initial.isNotEmpty &&
        (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty)) {
      _urlCtrl = TextEditingController();
      _error = 'Tautan config ditolak: hanya alamat https:// yang diizinkan.';
    } else {
      _urlCtrl = TextEditingController(text: initial);
    }
  }

  @override
  void didUpdateWidget(covariant ImportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.initialUrl?.trim() ?? '';
    if (incoming.isNotEmpty && incoming != oldWidget.initialUrl) {
      final parsed = Uri.tryParse(incoming);
      if (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty) {
        setState(() {
          _error = 'Tautan config ditolak: hanya alamat https:// yang diizinkan.';
          _preview = null;
          _challengeUrl = null;
        });
      } else {
        setState(() {
          _urlCtrl.text = incoming;
          _error = null;
          _preview = null;
          _challengeUrl = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _pasteCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchFromUrl() async {
    setState(() {
      _loading = true;
      _error = null;
      _challengeUrl = null;
      _preview = null;
    });
    try {
      final config =
          await ref.read(configImporterProvider).fromUrl(_urlCtrl.text);
      if (!mounted) return;
      setState(() => _preview = config);
    } on ChallengeError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _challengeUrl = e.url;
      });
    } on ConfigError catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } on SourceError catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickFile() async {
    setState(() {
      _error = null;
      _challengeUrl = null;
    });
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (bytes == null) return;
    _parseRaw(utf8.decode(bytes, allowMalformed: true));
  }

  void _parseRaw(String raw) {
    setState(() {
      _error = null;
      _challengeUrl = null;
      _preview = null;
    });
    try {
      final config = SourceConfig.parse(raw);
      if (config.id == 'mangadex') {
        throw const ConfigError('ID "mangadex" sudah dipakai sumber bawaan.');
      }
      setState(() => _preview = config);
    } on ConfigError catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _savePreview() async {
    final config = _preview;
    if (config == null) return;

    final installed = await ref.read(installedSourcesProvider.future);
    if (!mounted) return;
    final existing = installed.where((c) => c.id == config.id).firstOrNull;
    if (existing != null) {
      final downgrade = config.version < existing.version;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ganti Sumber?'),
          content: Text(
            downgrade
                ? 'Sumber "${config.id}" sudah terpasang dengan versi lebih '
                    'baru (v${existing.version} → v${config.version}). '
                    'Tetap ganti?'
                : 'Sumber "${config.id}" sudah ada (v${existing.version}). '
                    'Ganti dengan v${config.version}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      await ref.read(installedSourcesProvider.notifier).save(config);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sumber "${config.name}" disimpan.')),
      );
      Navigator.of(context).pop();
    } on ConfigError catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final challenge = _challengeUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('Impor Sumber')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('impor-url'),
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'URL Config JSON (https://)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const Key('impor-ambil'),
                  onPressed: _loading ? null : _fetchFromUrl,
                  child: const Text('Ambil URL'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const Key('impor-berkas'),
                onPressed: _loading ? null : _pickFile,
                icon: const Icon(Icons.folder_open),
                label: const Text('Pilih Berkas'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('impor-tempel'),
            controller: _pasteCtrl,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Atau tempel JSON langsung',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _parseRaw(_pasteCtrl.text),
            child: const Text('Pratinjau JSON'),
          ),
          if (_loading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (challenge != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('buka-browser'),
              onPressed: () =>
                  launchUrl(challenge, mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_browser),
              label: const Text('Buka di browser'),
            ),
          ],
          if (preview != null) ...[
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('ID: ${preview.id} • v${preview.version}'),
                    const SizedBox(height: 4),
                    Text(
                      'Host mirror: '
                      '${preview.mirrors.map((u) => u.host).join(', ')}',
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Peringatan: pastikan kamu mempercayai pembuat config '
                      'ini sebelum menyimpan.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('impor-simpan'),
                      onPressed: _savePreview,
                      child: const Text('Simpan Sumber'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
