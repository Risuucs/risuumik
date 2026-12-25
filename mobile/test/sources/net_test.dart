import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/net/address_guard.dart';
import 'package:risuumik/sources/net/doh_resolver.dart';
import 'package:risuumik/sources/net/source_http.dart';
import 'package:risuumik/sources/source_error.dart';

const _publik = '93.184.216.34';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final ResponseBody Function(Uri url) handler;
  final seen = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    seen.add(options.uri);
    return handler(options.uri);
  }

  @override
  void close({bool force = false}) {}
}

DohResolver _system(Map<String, String> hosts) => DohResolver(
      mode: () => DohMode.off,
      systemLookup: (host) async => [InternetAddress(hosts[host] ?? _publik)],
    );

ResponseBody _reply(int status, {String body = '', Map<String, String>? h}) {
  return ResponseBody.fromString(body, status, headers: {
    for (final e in (h ?? const <String, String>{}).entries) e.key: [e.value],
  });
}

String _dns(int type, String data, {int ttl = 300}) =>
    '{"Status":0,"Answer":[{"type":$type,"TTL":$ttl,"data":"$data"}]}';

void main() {
  test('alamat internal ditolak, alamat publik diterima', () {
    for (final ip in [
      '0.0.0.0',
      '127.0.0.1',
      '10.0.0.1',
      '100.64.0.1',
      '172.16.0.1',
      '192.168.1.1',
      '169.254.1.1',
      '224.0.0.1',
      '::',
      '::1',
      'fc00::1',
      'fe80::1',
      '::ffff:127.0.0.1',
      '64:ff9b::a00:1',
    ]) {
      expect(isBlockedAddress(InternetAddress(ip)), isTrue, reason: ip);
    }
    for (final ip in [_publik, '172.32.0.1', '2606:4700::1111']) {
      expect(isBlockedAddress(InternetAddress(ip)), isFalse, reason: ip);
    }
  });

  group('DohResolver', () {
    test('membaca A dan AAAA, IPv4 lebih dulu', () async {
      final resolver = DohResolver(
        mode: () => DohMode.cloudflare,
        transport: (mode, host, type) async => type == 'A'
            ? _dns(1, _publik)
            : _dns(28, '2606:4700::1111'),
      );
      final result = await resolver.resolve('komik.example');
      expect(result.used, DnsUsed.doh);
      expect(result.addresses.map((a) => a.address),
          [_publik, '2606:4700::1111']);
    });

    test('TTL di bawah 30 detik disimpan 30 detik', () async {
      var now = DateTime.utc(2026);
      var calls = 0;
      final resolver = DohResolver(
        mode: () => DohMode.google,
        now: () => now,
        transport: (mode, host, type) async {
          calls++;
          return _dns(1, _publik, ttl: 5);
        },
      );
      await resolver.resolve('komik.example');
      final first = calls;
      now = now.add(const Duration(seconds: 29));
      await resolver.resolve('komik.example');
      expect(calls, first);
      now = now.add(const Duration(seconds: 2));
      await resolver.resolve('komik.example');
      expect(calls, greaterThan(first));
    });

    test('DoH gagal jatuh ke DNS sistem', () async {
      final resolver = DohResolver(
        mode: () => DohMode.cloudflare,
        transport: (mode, host, type) async => throw const SocketException('x'),
        systemLookup: (host) async => [InternetAddress(_publik)],
      );
      expect((await resolver.resolve('komik.example')).used, DnsUsed.system);
    });

    test('Nonaktif tidak memanggil transport', () async {
      var calls = 0;
      final resolver = DohResolver(
        mode: () => DohMode.off,
        transport: (mode, host, type) async {
          calls++;
          return _dns(1, _publik);
        },
        systemLookup: (host) async => [InternetAddress(_publik)],
      );
      await resolver.resolve('komik.example');
      expect(calls, 0);
    });

    test('jawaban berisi alamat privat saja ditolak', () async {
      final resolver = DohResolver(
        mode: () => DohMode.cloudflare,
        transport: (mode, host, type) async =>
            type == 'A' ? _dns(1, '192.168.1.1') : '{"Status":0}',
      );
      await expectLater(
          resolver.resolve('komik.example'), throwsA(isA<NetworkError>()));
    });
  });

  group('DioSourceHttp', () {
    final url = Uri.parse('https://komik.example/a');

    DioSourceHttp http(_Adapter adapter, [Map<String, String>? hosts]) =>
        DioSourceHttp(_system(hosts ?? const {}), adapter: adapter);

    test('mengembalikan isi dan URL akhir setelah redirect', () async {
      final adapter = _Adapter((u) => u.path == '/a'
          ? _reply(302, h: {'location': '/b'})
          : _reply(200, body: 'halo'));
      final response = await http(adapter).get(url);
      expect(response.body, 'halo');
      expect(response.url.path, '/b');
    });

    test('skema http ditolak tanpa permintaan', () async {
      final adapter = _Adapter((u) => _reply(200));
      await expectLater(
        http(adapter).get(Uri.parse('http://komik.example/a')),
        throwsA(isA<NetworkError>()),
      );
      expect(adapter.seen, isEmpty);
    });

    test('redirect ke http ditolak', () async {
      final adapter = _Adapter(
          (u) => _reply(302, h: {'location': 'http://komik.example/b'}));
      await expectLater(
          http(adapter).get(url), throwsA(isA<NetworkError>()));
      expect(adapter.seen.length, 1);
    });

    test('redirect ke host beralamat privat ditolak', () async {
      final adapter = _Adapter(
          (u) => _reply(302, h: {'location': 'https://jahat.example/'}));
      await expectLater(
        http(adapter, {'jahat.example': '127.0.0.1'}).get(url),
        throwsA(isA<NetworkError>()),
      );
      expect(adapter.seen.length, 1);
    });

    test('lebih dari 5 redirect ditolak', () async {
      final adapter = _Adapter((u) => _reply(302, h: {'location': '/a'}));
      await expectLater(
          http(adapter).get(url), throwsA(isA<NetworkError>()));
      expect(adapter.seen.length, 6);
    });

    test('status dipetakan ke error', () async {
      Future<void> check(int status, Matcher matcher,
          {Map<String, String>? h}) {
        return expectLater(
          http(_Adapter((u) => _reply(status, h: h))).get(url),
          throwsA(matcher),
        );
      }

      await check(404, isA<NotFoundError>());
      await check(429, isA<RateLimitError>());
      await check(403, isA<ChallengeError>(), h: {'cf-mitigated': 'challenge'});
      await check(
          502, isA<NetworkError>().having((e) => e.status, 'status', 502));
    });
  });
}
