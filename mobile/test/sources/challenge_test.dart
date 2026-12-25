import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/net/challenge.dart';
import 'package:risuumik/sources/net/source_http.dart';

SourceResponse _r(int status,
        {String body = '', Map<String, List<String>> headers = const {}}) =>
    SourceResponse(
      status: status,
      headers: headers,
      bytes: Uint8List.fromList(utf8.encode(body)),
      url: Uri.parse('https://komik.example/'),
    );

void main() {
  test('header cf-mitigated pada 403 atau 503 adalah tantangan', () {
    const h = {
      'cf-mitigated': ['challenge']
    };
    expect(isChallenge(_r(403, headers: h)), isTrue);
    expect(isChallenge(_r(503, headers: h)), isTrue);
  });

  test('halaman verifikasi dikenali dari isinya', () {
    expect(isChallenge(_r(503, body: '<title>Just a moment...</title>')),
        isTrue);
    expect(isChallenge(_r(403, body: '<div class="cf-turnstile"></div>')),
        isTrue);
  });

  test('403, 503, dan 200 biasa bukan tantangan', () {
    expect(isChallenge(_r(403, body: 'Forbidden')), isFalse);
    expect(isChallenge(_r(503, body: 'Maintenance')), isFalse);
    expect(isChallenge(_r(200, body: '<div class="g-recaptcha"></div>')),
        isFalse);
  });
}
