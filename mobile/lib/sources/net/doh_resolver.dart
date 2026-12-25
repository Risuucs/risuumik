import 'dart:convert';
import 'dart:io';

import '../source_error.dart';
import 'address_guard.dart';

enum DohMode { cloudflare, google, off }

enum DnsUsed { doh, system }

/// Mengembalikan badan JSON untuk satu pertanyaan DNS (`type`: A atau AAAA).
typedef DohTransport = Future<String> Function(
    DohMode mode, String host, String type);

typedef SystemLookup = Future<List<InternetAddress>> Function(String host);

const kDohTimeout = Duration(seconds: 5);
const _minTtl = 30;
const _maxTtl = 600;

class DohResolver {
  DohResolver({
    required DohMode Function() mode,
    DohTransport? transport,
    SystemLookup? systemLookup,
    DateTime Function()? now,
  })  : _mode = mode,
        _transport = transport ?? _httpTransport,
        _systemLookup = systemLookup ?? InternetAddress.lookup,
        _now = now ?? DateTime.now;

  final DohMode Function() _mode;
  final DohTransport _transport;
  final SystemLookup _systemLookup;
  final DateTime Function() _now;
  final _cache =
      <String, ({List<InternetAddress> addresses, DateTime expires})>{};

  /// Alamat publik untuk `host`, IPv4 lebih dulu. Alamat internal dibuang;
  /// bila tidak ada yang tersisa, melempar `NetworkError`.
  Future<({List<InternetAddress> addresses, DnsUsed used})> resolve(
      String host) async {
    final literal = InternetAddress.tryParse(host);
    if (literal != null) {
      return (addresses: _allowed([literal]), used: DnsUsed.system);
    }
    final mode = _mode();
    if (mode != DohMode.off) {
      final key = '${mode.name}/${host.toLowerCase()}';
      final hit = _cache[key];
      if (hit != null && _now().isBefore(hit.expires)) {
        return (addresses: hit.addresses, used: DnsUsed.doh);
      }
      final answer = await _ask(mode, host);
      if (answer != null) {
        final addresses = _allowed(answer.addresses);
        _cache[key] = (
          addresses: addresses,
          expires: _now().add(Duration(seconds: answer.ttl)),
        );
        return (addresses: addresses, used: DnsUsed.doh);
      }
    }
    final List<InternetAddress> system;
    try {
      system = await _systemLookup(host).timeout(kDohTimeout);
    } on Exception {
      throw const NetworkError('Nama sumber tidak ditemukan (DNS).');
    }
    return (addresses: _allowed(system), used: DnsUsed.system);
  }

  List<InternetAddress> _allowed(List<InternetAddress> addresses) {
    final result = [
      for (final a in addresses)
        if (!isBlockedAddress(a) && a.type == InternetAddressType.IPv4) a,
      for (final a in addresses)
        if (!isBlockedAddress(a) && a.type == InternetAddressType.IPv6) a,
    ];
    if (result.isEmpty) {
      throw const NetworkError('Alamat sumber tidak diizinkan atau kosong.');
    }
    return List.unmodifiable(result);
  }

  /// null = DoH gagal. Daftar kosong = DoH menjawab "tidak ada".
  Future<({List<InternetAddress> addresses, int ttl})?> _ask(
      DohMode mode, String host) async {
    Future<({List<InternetAddress> addresses, int ttl})?> one(
        String type, int code) async {
      try {
        final body = await _transport(mode, host, type).timeout(kDohTimeout);
        final json = jsonDecode(body);
        // 0 = NOERROR, 3 = NXDOMAIN. Selain itu dianggap gagal.
        if (json is! Map || (json['Status'] != 0 && json['Status'] != 3)) {
          return null;
        }
        final addresses = <InternetAddress>[];
        var ttl = _maxTtl;
        final answers = json['Answer'];
        for (final a in answers is List ? answers : const []) {
          if (a is! Map || a['type'] != code) continue;
          final data = a['data'];
          final ip = data is String ? InternetAddress.tryParse(data) : null;
          if (ip == null) continue;
          addresses.add(ip);
          final t = a['TTL'];
          if (t is int && t < ttl) ttl = t;
        }
        return (addresses: addresses, ttl: ttl < _minTtl ? _minTtl : ttl);
      } on Exception {
        return null;
      }
    }

    final results = await Future.wait([one('A', 1), one('AAAA', 28)]);
    final ok = results.nonNulls.toList();
    final addresses = [for (final r in ok) ...r.addresses];
    // Satu jenis gagal dan yang lain kosong: belum tentu "tidak ada".
    if (addresses.isEmpty && ok.length < 2) return null;
    var ttl = _maxTtl;
    for (final r in ok) {
      if (r.addresses.isNotEmpty && r.ttl < ttl) ttl = r.ttl;
    }
    return (addresses: addresses, ttl: ttl);
  }
}

/// Permintaan DoH memakai IP tertanam agar tidak bergantung pada DNS ISP.
/// Nama host tetap dipakai untuk SNI dan pemeriksaan sertifikat.
Future<String> _httpTransport(DohMode mode, String host, String type) async {
  final google = mode == DohMode.google;
  final server = google ? 'dns.google' : 'cloudflare-dns.com';
  final ips = google ? ['8.8.8.8', '8.8.4.4'] : ['1.1.1.1', '1.0.0.1'];
  final url = Uri.https(
    server,
    google ? '/resolve' : '/dns-query',
    {'name': host, 'type': type},
  );
  Object? failure;
  for (final ip in ips) {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 2)
      ..findProxy = ((_) => 'DIRECT');
    client.connectionFactory = (uri, proxyHost, proxyPort) async {
      final task = await Socket.startConnect(InternetAddress(ip), uri.port);
      return ConnectionTask.fromSocket(
        task.socket.then((s) => SecureSocket.secure(s, host: uri.host)),
        task.cancel,
      );
    };
    try {
      final request = await client.getUrl(url);
      request.headers.set(HttpHeaders.acceptHeader, 'application/dns-json');
      final response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('DoH ${response.statusCode}');
      }
      return await response.transform(utf8.decoder).join();
    } on Exception catch (e) {
      failure = e;
    } finally {
      client.close(force: true);
    }
  }
  throw HttpException('DoH gagal: $failure');
}
