import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../core/app_version.dart';
import '../source_error.dart';
import 'challenge.dart';
import 'doh_resolver.dart';
import 'source_cookie_jar.dart';

const _maxBytes = 10 * 1024 * 1024;
const _maxRedirects = 5;
const _connectTimeout = Duration(seconds: 8);
const _totalTimeout = Duration(seconds: 30);

/// `HttpClient` yang menyambung ke alamat hasil `resolver`, dengan SNI dan
/// pemeriksaan sertifikat atas nama asli. Hanya https.
HttpClient createSourceHttpClient(DohResolver resolver) {
  final client = HttpClient()
    ..userAgent = 'RisuuMik/$kAppVersion'
    ..findProxy = ((_) => 'DIRECT');
  client.connectionFactory = (uri, proxyHost, proxyPort) async {
    if (uri.scheme != 'https') {
      throw const SocketException('Hanya https.');
    }
    var cancelled = false;
    ConnectionTask<Socket>? current;

    Future<SecureSocket> connect() async {
      final resolved = await resolver.resolve(uri.host);
      Object failure = const SocketException('Sambungan dibatalkan.');
      for (final address in resolved.addresses) {
        if (cancelled) break;
        Socket? socket;
        try {
          final task = await Socket.startConnect(address, uri.port);
          current = task;
          socket = await task.socket.timeout(_connectTimeout);
          final secure = await SecureSocket.secure(socket, host: uri.host)
              .timeout(_connectTimeout);
          if (cancelled) {
            secure.destroy();
            break;
          }
          return secure;
        } on Exception catch (e) {
          failure = e;
          current?.cancel();
          socket?.destroy();
        }
      }
      throw failure;
    }

    return ConnectionTask.fromSocket(connect(), () {
      cancelled = true;
      current?.cancel();
    });
  };
  return client;
}

class SourceResponse {
  SourceResponse({
    required this.status,
    required this.headers,
    required this.bytes,
    required this.url,
  });

  final int status;

  /// Nama header huruf kecil.
  final Map<String, List<String>> headers;
  final Uint8List bytes;

  /// URL akhir setelah redirect.
  final Uri url;

  late final String body = utf8.decode(bytes, allowMalformed: true);

  String? header(String name) => headers[name.toLowerCase()]?.firstOrNull;
}

abstract class SourceHttp {
  /// Melempar `SourceError`. Hanya status 2xx yang dikembalikan.
  Future<SourceResponse> get(Uri url, {Map<String, String> headers = const {}});

  /// Mengirim JSON dengan POST. Melempar `SourceError` bila bukan 2xx.
  Future<SourceResponse> postJson(Uri url, Object body,
      {Map<String, String> headers = const {}});

  /// Mengirim form urlencoded dengan POST. Melempar `SourceError` bila bukan 2xx.
  Future<SourceResponse> postForm(Uri url, Map<String, String> fields,
      {Map<String, String> headers = const {}});
}

class DioSourceHttp implements SourceHttp {
  DioSourceHttp(
    this._resolver, {
    HttpClientAdapter? adapter,
    SourceCookieJar? cookieJar,
  })  : _cookieJar = cookieJar,
        _dio = Dio(BaseOptions(
          followRedirects: false,
          responseType: ResponseType.stream,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 15),
        )) {
    _dio.httpClientAdapter = adapter ??
        IOHttpClientAdapter(
          createHttpClient: () => createSourceHttpClient(_resolver),
        );
  }

  final DohResolver _resolver;
  final SourceCookieJar? _cookieJar;
  final Dio _dio;

  Map<String, String> _withCookies(Uri url, Map<String, String> headers) {
    final jar = _cookieJar;
    if (jar == null) return headers;
    final cookie = jar.cookieHeaderFor(url);
    final ua = jar.userAgentFor(url);
    if (cookie == null && ua == null) return headers;

    final hasCookie = headers.keys.any((k) => k.toLowerCase() == 'cookie');
    final hasUa = headers.keys.any((k) => k.toLowerCase() == 'user-agent');
    if ((cookie == null || hasCookie) && (ua == null || hasUa)) {
      return headers;
    }

    return {
      if (cookie != null && !hasCookie) 'cookie': cookie,
      if (ua != null && !hasUa) 'user-agent': ua,
      ...headers,
    };
  }

  @override
  Future<SourceResponse> get(Uri url,
      {Map<String, String> headers = const {}}) async {
    final cancel = CancelToken();
    try {
      return await _follow(url, headers, cancel).timeout(_totalTimeout);
    } on TimeoutException {
      cancel.cancel();
      throw const NetworkError('Sumber terlalu lama menjawab.');
    } on DioException catch (e) {
      final cause = e.error;
      if (cause is SourceError) throw cause;
      throw const NetworkError();
    } on IOException {
      throw const NetworkError();
    }
  }

  @override
  Future<SourceResponse> postJson(Uri url, Object body,
      {Map<String, String> headers = const {}}) {
    return _post(
      url,
      jsonEncode(body),
      contentType: 'application/json',
      headers: headers,
    );
  }

  @override
  Future<SourceResponse> postForm(Uri url, Map<String, String> fields,
      {Map<String, String> headers = const {}}) {
    final encoded = Uri(queryParameters: fields).query;
    return _post(
      url,
      encoded,
      contentType: 'application/x-www-form-urlencoded',
      headers: headers,
    );
  }

  Future<SourceResponse> _post(
    Uri url,
    String body, {
    required String contentType,
    Map<String, String> headers = const {},
  }) async {
    if (url.scheme != 'https' || url.host.isEmpty) {
      throw const NetworkError('Hanya alamat https yang diizinkan.');
    }
    final cancel = CancelToken();
    try {
      await _resolver.resolve(url.host);
      final response = await _dio
          .postUri<ResponseBody>(
            url,
            data: body,
            options: Options(headers: _withCookies(url, {
              'content-type': contentType,
              ...headers,
            })),
            cancelToken: cancel,
          )
          .timeout(_totalTimeout);
      final data = response.data!;
      final status = response.statusCode ?? 0;
      final found = {
        for (final e in response.headers.map.entries)
          e.key.toLowerCase(): e.value,
      };
      final result = SourceResponse(
        status: status,
        headers: found,
        bytes: await _read(data.stream),
        url: url,
      );
      _check(result);
      return result;
    } on TimeoutException {
      cancel.cancel();
      throw const NetworkError('Sumber terlalu lama menjawab.');
    } on DioException catch (e) {
      final cause = e.error;
      if (cause is SourceError) throw cause;
      throw const NetworkError();
    } on IOException {
      throw const NetworkError();
    }
  }

  Future<SourceResponse> _follow(
      Uri url, Map<String, String> headers, CancelToken cancel) async {
    var current = url;
    for (var hop = 0; hop <= _maxRedirects; hop++) {
      if (current.scheme != 'https' || current.host.isEmpty) {
        throw const NetworkError('Hanya alamat https yang diizinkan.');
      }
      // Diperiksa tiap lompatan, termasuk tujuan redirect.
      await _resolver.resolve(current.host);
      final response = await _dio.getUri<ResponseBody>(
        current,
        options: Options(headers: _withCookies(current, headers)),
        cancelToken: cancel,
      );
      final data = response.data!;
      final status = response.statusCode ?? 0;
      final found = {
        for (final e in response.headers.map.entries)
          e.key.toLowerCase(): e.value,
      };
      final location = found['location']?.firstOrNull;
      if (const {301, 302, 303, 307, 308}.contains(status) &&
          location != null) {
        await data.stream.listen(null).cancel();
        final next = Uri.tryParse(location);
        if (next == null) throw const NetworkError('Redirect tidak sah.');
        current = current.resolveUri(next);
        continue;
      }
      final result = SourceResponse(
        status: status,
        headers: found,
        bytes: await _read(data.stream),
        url: current,
      );
      _check(result);
      return result;
    }
    throw const NetworkError('Terlalu banyak redirect.');
  }

  Future<Uint8List> _read(Stream<Uint8List> stream) async {
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      buffer.add(chunk);
      if (buffer.length > _maxBytes) {
        throw const NetworkError('Respons sumber terlalu besar.');
      }
    }
    return buffer.takeBytes();
  }

  void _check(SourceResponse r) {
    if (r.status >= 200 && r.status < 300) return;
    if (isChallenge(r)) throw ChallengeError(r.url);
    if (r.status == 404 || r.status == 410) throw const NotFoundError();
    if (r.status == 429) throw const RateLimitError();
    throw NetworkError('Sumber menolak permintaan (kode ${r.status}).', r.status);
  }
}
