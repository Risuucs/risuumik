import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/net/doh_resolver.dart';
import 'package:risuumik/sources/net/source_cookie_jar.dart';
import 'package:risuumik/sources/net/source_http.dart';

const _publik = '93.184.216.34';

class _HeaderCapturingAdapter implements HttpClientAdapter {
  _HeaderCapturingAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final captured = <({Uri uri, Map<String, dynamic> headers})>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured.add((uri: options.uri, headers: Map.of(options.headers)));
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

DohResolver _systemResolver() => DohResolver(
      mode: () => DohMode.off,
      systemLookup: (_) async => [InternetAddress(_publik)],
    );

void main() {
  test('normalisasi host lowercase dan isolasi antar host', () {
    final jar = SourceCookieJar();
    final uriA = Uri.parse('https://S2.Shinigami.MX/chapter/1');
    final uriALower = Uri.parse('https://s2.shinigami.mx/api/list');
    final uriB = Uri.parse('https://v8.kiryuu.to/');

    jar.saveCookies(
      uriA,
      'cf_clearance=abc123; session=xyz',
      userAgent: 'Mozilla/5.0 TestAgent',
    );

    expect(
      jar.cookieHeaderFor(uriALower),
      'cf_clearance=abc123; session=xyz',
    );
    expect(jar.userAgentFor(uriALower), 'Mozilla/5.0 TestAgent');
    expect(jar.cookieHeaderFor(uriB), isNull);
    expect(jar.userAgentFor(uriB), isNull);
  });

  test('merge cookie menimpa nama yang sama dan mengabaikan atribut standar',
      () {
    final jar = SourceCookieJar();
    final uri = Uri.parse('https://example.com/');

    jar.saveCookies(uri, 'a=1; b=2; Path=/; Secure; HttpOnly');
    jar.saveCookies(uri, 'b=99; c=3; Domain=example.com; SameSite=Lax');

    expect(jar.cookieHeaderFor(uri), 'a=1; b=99; c=3');
  });

  test('clearHost dan clearAll menghapus data yang sesuai', () {
    final jar = SourceCookieJar();
    final uriA = Uri.parse('https://a.example/');
    final uriB = Uri.parse('https://b.example/');

    jar.saveCookies(uriA, 't=1', userAgent: 'UA-A');
    jar.saveCookies(uriB, 't=2', userAgent: 'UA-B');

    jar.clearHost('A.EXAMPLE');
    expect(jar.cookieHeaderFor(uriA), isNull);
    expect(jar.userAgentFor(uriA), isNull);
    expect(jar.cookieHeaderFor(uriB), 't=2');
    expect(jar.userAgentFor(uriB), 'UA-B');

    jar.clearAll();
    expect(jar.cookieHeaderFor(uriB), isNull);
    expect(jar.userAgentFor(uriB), isNull);
  });

  test('DioSourceHttp mengirim Cookie dan User-Agent hanya ke host yang cocok',
      () async {
    final jar = SourceCookieJar()
      ..saveCookies(
        Uri.parse('https://verified.example/'),
        'cf_clearance=ok123',
        userAgent: 'WebViewUA/1.0',
      );
    final adapter = _HeaderCapturingAdapter((options) {
      if (options.uri.path == '/redir') {
        return ResponseBody.fromString('', 302, headers: {
          'location': ['https://other.example/final'],
        });
      }
      return ResponseBody.fromString('ok', 200);
    });
    final http = DioSourceHttp(
      _systemResolver(),
      adapter: adapter,
      cookieJar: jar,
    );

    await http.get(Uri.parse('https://verified.example/page'));
    await http.get(Uri.parse('https://other.example/page'));
    await http.get(Uri.parse('https://verified.example/redir'));

    expect(adapter.captured[0].headers['cookie'], 'cf_clearance=ok123');
    expect(adapter.captured[0].headers['user-agent'], 'WebViewUA/1.0');

    expect(adapter.captured[1].headers['cookie'], isNull);
    expect(adapter.captured[1].headers['user-agent'], isNull);

    // Redirect hop 1 ke verified.example membawa cookie;
    // hop 2 ke other.example tidak membawa cookie verified.example.
    expect(adapter.captured[2].headers['cookie'], 'cf_clearance=ok123');
    expect(adapter.captured[3].headers['cookie'], isNull);
    expect(adapter.captured[3].headers['user-agent'], isNull);
  });

  test('header eksplisit dari pemanggil tidak ditimpa SourceCookieJar',
      () async {
    final jar = SourceCookieJar()
      ..saveCookies(
        Uri.parse('https://verified.example/'),
        'cf_clearance=jar_cookie',
        userAgent: 'JarUA/1.0',
      );
    final adapter = _HeaderCapturingAdapter(
      (_) => ResponseBody.fromString('ok', 200),
    );
    final http = DioSourceHttp(
      _systemResolver(),
      adapter: adapter,
      cookieJar: jar,
    );

    await http.get(
      Uri.parse('https://verified.example/page'),
      headers: const {
        'Cookie': 'custom=1',
        'User-Agent': 'CustomUA/2.0',
      },
    );

    expect(adapter.captured.single.headers['Cookie'], 'custom=1');
    expect(adapter.captured.single.headers['User-Agent'], 'CustomUA/2.0');
    expect(adapter.captured.single.headers.containsKey('cookie'), isFalse);
  });
}
