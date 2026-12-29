import 'dart:convert';
import 'dart:typed_data';

import 'package:risuumik/sources/net/source_http.dart';

typedef RecordedRequest = ({
  String method,
  Uri url,
  Map<String, String> headers,
  Object? body,
});

class FakeSourceHttp implements SourceHttp {
  FakeSourceHttp(this._onGet, {this._onPost, this._onPostForm});

  final SourceResponse Function(Uri url, Map<String, String> headers) _onGet;
  final SourceResponse Function(Uri url, Object body)? _onPost;
  final SourceResponse Function(
    Uri url,
    Map<String, String> fields,
    Map<String, String> headers,
  )? _onPostForm;
  final requests = <RecordedRequest>[];

  static SourceResponse json(Uri url, Object body, {int status = 200}) {
    return SourceResponse(
      status: status,
      headers: const {
        'content-type': ['application/json']
      },
      bytes: Uint8List.fromList(utf8.encode(jsonEncode(body))),
      url: url,
    );
  }

  @override
  Future<SourceResponse> get(Uri url,
      {Map<String, String> headers = const {}}) async {
    requests.add((method: 'GET', url: url, headers: headers, body: null));
    return _onGet(url, headers);
  }

  @override
  Future<SourceResponse> postJson(Uri url, Object body,
      {Map<String, String> headers = const {}}) async {
    requests.add((method: 'POST', url: url, headers: headers, body: body));
    final handler = _onPost;
    if (handler != null) return handler(url, body);
    return json(url, const {'result': 'ok'});
  }

  @override
  Future<SourceResponse> postForm(Uri url, Map<String, String> fields,
      {Map<String, String> headers = const {}}) async {
    requests.add((method: 'POST', url: url, headers: headers, body: fields));
    final handler = _onPostForm;
    if (handler != null) return handler(url, fields, headers);
    return json(url, const {'result': 'ok'});
  }
}
