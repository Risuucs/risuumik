/// Penyimpanan cookie dan User-Agent sementara di memori per host setelah
/// pengguna menyelesaikan verifikasi manual di WebView.
///
/// Tidak pernah ditulis ke disk atau dikirim ke server pihak ketiga/Supabase.
class SourceCookieJar {
  final Map<String, Map<String, String>> _cookies = {};
  final Map<String, String> _userAgents = {};

  String _hostKey(Uri uri) => uri.host.trim().toLowerCase();

  /// Menyimpan cookie mentah (format `a=1; b=2`) dan [userAgent] opsional
  /// untuk host dari [uri]. Cookie baru menimpa cookie lama dengan nama sama.
  void saveCookies(
    Uri uri,
    String rawCookieHeader, {
    String? userAgent,
  }) {
    final host = _hostKey(uri);
    if (host.isEmpty) return;

    final parsed = _parseCookieHeader(rawCookieHeader);
    if (parsed.isNotEmpty) {
      final existing = _cookies.putIfAbsent(host, () => <String, String>{});
      existing.addAll(parsed);
    }

    final ua = userAgent?.trim();
    if (ua != null && ua.isNotEmpty) {
      _userAgents[host] = ua;
    }
  }

  /// Header `Cookie` (`a=1; b=2`) untuk host dari [uri], atau `null` bila kosong.
  String? cookieHeaderFor(Uri uri) {
    final host = _hostKey(uri);
    if (host.isEmpty) return null;
    final map = _cookies[host];
    if (map == null || map.isEmpty) return null;
    return map.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  /// `User-Agent` tersimpan untuk host dari [uri], atau `null` bila belum ada.
  String? userAgentFor(Uri uri) {
    final host = _hostKey(uri);
    if (host.isEmpty) return null;
    return _userAgents[host];
  }

  /// Menghapus cookie dan User-Agent untuk satu [host].
  void clearHost(String host) {
    final key = host.trim().toLowerCase();
    if (key.isEmpty) return;
    _cookies.remove(key);
    _userAgents.remove(key);
  }

  /// Menghapus seluruh cookie dan User-Agent tersimpan.
  void clearAll() {
    _cookies.clear();
    _userAgents.clear();
  }

  static Map<String, String> _parseCookieHeader(String raw) {
    final result = <String, String>{};
    for (final part in raw.split(';')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final eq = trimmed.indexOf('=');
      if (eq <= 0) continue;
      final name = trimmed.substring(0, eq).trim();
      final value = trimmed.substring(eq + 1).trim();
      if (name.isEmpty) continue;
      const ignored = {
        'path',
        'domain',
        'expires',
        'max-age',
        'samesite',
        'secure',
        'httponly',
      };
      if (ignored.contains(name.toLowerCase())) continue;
      result[name] = value;
    }
    return result;
  }
}
