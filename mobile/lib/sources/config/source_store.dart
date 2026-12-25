import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../net/doh_resolver.dart';
import 'source_config.dart';

const _disabledKey = 'sources.disabled';
const _dohKey = 'sources.doh_mode';
const _reservedSourceId = 'mangadex';

abstract class SourceStore {
  Future<List<SourceConfig>> load();
  Future<void> save(SourceConfig config);
  Future<void> remove(String id);
  Future<Set<String>> disabledIds();
  Future<void> setEnabled(String id, bool on);
  Future<DohMode> dohMode();
  Future<void> setDohMode(DohMode mode);
}

class FileSourceStore implements SourceStore {
  FileSourceStore({
    Future<Directory> Function()? baseDir,
    Future<SharedPreferences> Function()? prefs,
  })  : _baseDir = baseDir ?? getApplicationSupportDirectory,
        _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<Directory> Function() _baseDir;
  final Future<SharedPreferences> Function() _prefs;

  Future<Directory> _sourcesDir() async {
    final base = await _baseDir();
    final dir = Directory('${base.path}${Platform.pathSeparator}sources');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  File _fileFor(Directory dir, String id) {
    if (!RegExp(r'^[a-z0-9-]{2,32}$').hasMatch(id)) {
      throw const ConfigError('id sumber tidak sah.');
    }
    return File('${dir.path}${Platform.pathSeparator}$id.json');
  }

  @override
  Future<List<SourceConfig>> load() async {
    final dir = await _sourcesDir();
    final configs = <SourceConfig>[];
    await for (final entity in dir.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final raw = await entity.readAsString();
        final config = SourceConfig.parse(raw);
        if (config.id == _reservedSourceId) continue;
        configs.add(config);
      } on Object {
        // Berkas rusak dilewati agar app dan sumber lain tetap jalan.
      }
    }
    configs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return configs;
  }

  @override
  Future<void> save(SourceConfig config) async {
    if (config.id == _reservedSourceId) {
      throw const ConfigError('ID "mangadex" sudah dipakai sumber bawaan.');
    }
    final dir = await _sourcesDir();
    final file = _fileFor(dir, config.id);
    await file.writeAsString(config.toJson(), flush: true);
  }

  @override
  Future<void> remove(String id) async {
    final dir = await _sourcesDir();
    final file = _fileFor(dir, id);
    if (await file.exists()) {
      await file.delete();
    }
    final prefs = await _prefs();
    final disabled = (prefs.getStringList(_disabledKey) ?? const []).toSet();
    if (disabled.remove(id)) {
      await prefs.setStringList(_disabledKey, disabled.toList());
    }
  }

  @override
  Future<Set<String>> disabledIds() async {
    final prefs = await _prefs();
    return (prefs.getStringList(_disabledKey) ?? const []).toSet();
  }

  @override
  Future<void> setEnabled(String id, bool on) async {
    final prefs = await _prefs();
    final disabled = (prefs.getStringList(_disabledKey) ?? const []).toSet();
    if (on) {
      disabled.remove(id);
    } else {
      disabled.add(id);
    }
    await prefs.setStringList(_disabledKey, disabled.toList());
  }

  @override
  Future<DohMode> dohMode() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_dohKey);
    for (final mode in DohMode.values) {
      if (mode.name == raw) return mode;
    }
    return DohMode.cloudflare;
  }

  @override
  Future<void> setDohMode(DohMode mode) async {
    final prefs = await _prefs();
    await prefs.setString(_dohKey, mode.name);
  }
}
