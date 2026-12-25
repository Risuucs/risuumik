import 'dart:async';

import '../net/source_http.dart';
import '../source_error.dart';
import 'source_config.dart';

const kConfigFetchTimeout = Duration(seconds: 10);

class ConfigImporter {
  ConfigImporter(this._http);

  final SourceHttp _http;

  Future<SourceConfig> fromUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const ConfigError('URL config harus memakai https:// yang sah.');
    }
    final SourceResponse response;
    try {
      response = await _http.get(uri).timeout(kConfigFetchTimeout);
    } on TimeoutException {
      throw const NetworkError('Pengambilan config melebihi 10 detik.');
    }
    final config = SourceConfig.parse(response.body);
    if (config.id == 'mangadex') {
      throw const ConfigError('ID "mangadex" sudah dipakai sumber bawaan.');
    }
    return config;
  }
}
