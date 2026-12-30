import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme.dart';
import '../providers.dart';

/// Membuka [ChallengeWebViewScreen] untuk verifikasi manual oleh pengguna.
/// Mengembalikan `true` jika pengguna menekan **Selesai** dan cookie tersimpan.
Future<bool> openChallengeVerification(
  BuildContext context, {
  required Uri url,
  required String sourceName,
}) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => ChallengeWebViewScreen(
        initialUri: url,
        sourceName: sourceName,
      ),
    ),
  );
  return result == true;
}

/// Layar verifikasi manual berbasis WebView saat sumber mengembalikan
/// `ChallengeError` (mis. Cloudflare Turnstile / CAPTCHA).
///
/// Tidak ada bypass otomatis: pengguna sendiri yang menyelesaikan verifikasi.
/// Cookie dan User-Agent hanya disimpan in-memory per host di `SourceCookieJar`.
class ChallengeWebViewScreen extends ConsumerStatefulWidget {
  const ChallengeWebViewScreen({
    super.key,
    required this.initialUri,
    required this.sourceName,
  });

  final Uri initialUri;
  final String sourceName;

  @override
  ConsumerState<ChallengeWebViewScreen> createState() =>
      _ChallengeWebViewScreenState();
}

class _ChallengeWebViewScreenState
    extends ConsumerState<ChallengeWebViewScreen> {
  WebViewController? _controller;
  var _progress = 0;
  var _saving = false;
  String? _loadError;

  bool get _validHttps =>
      widget.initialUri.scheme == 'https' && widget.initialUri.host.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (!_validHttps) {
      _loadError = 'Alamat verifikasi tidak valid (hanya https).';
      return;
    }
    try {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.background)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
            onPageStarted: (_) {
              if (mounted) setState(() => _loadError = null);
            },
            onWebResourceError: (error) {
              if (mounted && error.isForMainFrame == true) {
                setState(() => _loadError = error.description);
              }
            },
            onNavigationRequest: (request) {
              final uri = Uri.tryParse(request.url);
              if (uri == null || uri.scheme != 'https') {
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ),
        )
        ..loadRequest(widget.initialUri);
      _controller = controller;
    } on Object {
      _loadError = 'WebView tidak tersedia di perangkat ini.';
    }
  }

  String _decodeJsString(Object raw) {
    final text = raw.toString().trim();
    if (text.isEmpty || text == 'null' || text == 'undefined') return '';
    try {
      final decoded = jsonDecode(text);
      if (decoded is String) return decoded;
    } on Object {
      // Bukan string JSON; gunakan teks apa adanya.
    }
    if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
      return text.substring(1, text.length - 1);
    }
    return text;
  }

  Future<void> _finish() async {
    final controller = _controller;
    if (_saving) return;
    if (controller == null) {
      Navigator.pop(context, false);
      return;
    }
    setState(() => _saving = true);
    try {
      final rawCookies =
          await controller.runJavaScriptReturningResult('document.cookie');
      final rawUa =
          await controller.runJavaScriptReturningResult('navigator.userAgent');
      final cookies = _decodeJsString(rawCookies);
      final ua = _decodeJsString(rawUa);
      ref.read(sourceCookieJarProvider).saveCookies(
            widget.initialUri,
            cookies,
            userAgent: ua.isEmpty ? null : ua,
          );
      if (mounted) Navigator.pop(context, true);
    } on Object {
      if (mounted) Navigator.pop(context, false);
    }
  }

  Future<void> _openExternal() async {
    await launchUrl(widget.initialUri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Text('Verifikasi ${widget.sourceName}'),
        actions: [
          IconButton(
            tooltip: 'Buka di browser',
            icon: const Icon(Icons.open_in_browser_rounded),
            onPressed: _openExternal,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Selesaikan verifikasi di bawah, lalu ketuk Selesai.',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  key: const Key('verifikasi-selesai'),
                  onPressed: _saving ? null : _finish,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(_saving ? '...' : 'Selesai'),
                ),
              ],
            ),
          ),
          if (_progress > 0 && _progress < 100 && _loadError == null)
            LinearProgressIndicator(
              value: (_progress / 100).clamp(0.0, 1.0),
              minHeight: 2,
              backgroundColor: AppColors.cardRaised,
              color: AppColors.primary,
            ),
          Expanded(
            child: _loadError != null || controller == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 40,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _loadError ?? 'Halaman verifikasi gagal dimuat.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _openExternal,
                            icon: const Icon(Icons.open_in_browser_rounded),
                            label: const Text('Buka di browser'),
                          ),
                        ],
                      ),
                    ),
                  )
                : WebViewWidget(controller: controller),
          ),
        ],
      ),
    );
  }
}
