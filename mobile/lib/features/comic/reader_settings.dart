import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('risuumik/device');

/// Fitur perangkat hanya pelengkap: kegagalan diabaikan.
Future<void> setKeepScreenOn(bool on) async {
  try {
    await _channel.invokeMethod<void>('keepScreenOn', on);
  } on Object {
    // Diabaikan.
  }
}

Future<int?> batteryLevel() async {
  try {
    return await _channel.invokeMethod<int>('battery');
  } on Object {
    return null;
  }
}

class ReaderSettings {
  const ReaderSettings({
    this.dataSaver = false,
    this.keepScreenOn = true,
    this.dim = 0,
  });

  final bool dataSaver;
  final bool keepScreenOn;

  /// Peredupan layar 0 sampai 0.7.
  final double dim;

  ReaderSettings copyWith({
    bool? dataSaver,
    bool? keepScreenOn,
    double? dim,
  }) =>
      ReaderSettings(
        dataSaver: dataSaver ?? this.dataSaver,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        dim: dim ?? this.dim,
      );
}

class ReaderSettingsNotifier extends Notifier<ReaderSettings> {
  var _changed = false;

  @override
  ReaderSettings build() {
    _load();
    return const ReaderSettings();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Jangan timpa pilihan yang dibuat saat masih memuat.
      if (_changed) return;
      state = ReaderSettings(
        dataSaver: prefs.getBool('reader.saver') ?? false,
        keepScreenOn: prefs.getBool('reader.keepOn') ?? true,
        dim: prefs.getDouble('reader.dim') ?? 0,
      );
    } on Object {
      // Pakai nilai bawaan.
    }
  }

  Future<void> save(ReaderSettings next) async {
    _changed = true;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reader.saver', next.dataSaver);
      await prefs.setBool('reader.keepOn', next.keepScreenOn);
      await prefs.setDouble('reader.dim', next.dim);
    } on Object {
      // Tetap berlaku untuk sesi ini.
    }
  }
}

final readerSettingsProvider =
    NotifierProvider<ReaderSettingsNotifier, ReaderSettings>(
  ReaderSettingsNotifier.new,
);
