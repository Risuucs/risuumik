import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Bergabung ke presence dan mengembalikan fungsi untuk keluar.
typedef PresenceJoin = void Function() Function();

/// Hadir selama ada reader terbuka dan app di depan.
class ReadingPresence {
  ReadingPresence(this._join, {this.onMinute});

  final PresenceJoin? _join;

  /// Dipanggil tiap menit selama ada yang membaca.
  final void Function()? onMinute;
  Timer? _timer;
  void Function()? _leave;
  var _readers = 0;
  var _foreground = true;

  void enter() {
    _readers++;
    _sync();
  }

  void exit() {
    _readers--;
    _sync();
  }

  void setForeground(bool value) {
    _foreground = value;
    _sync();
  }

  void _sync() {
    final wanted = _readers > 0 && _foreground;
    final minute = onMinute;
    if (wanted && minute != null) {
      _timer ??= Timer.periodic(const Duration(minutes: 1), (_) => minute());
    } else {
      _timer?.cancel();
      _timer = null;
    }
    if (wanted && _leave == null) {
      _leave = _join?.call();
    } else if (!wanted && _leave != null) {
      _leave!();
      _leave = null;
    }
  }
}

/// ID acak per sesi aplikasi. Tidak ada user_id yang dikirim.
PresenceJoin supabasePresenceJoin(SupabaseClient client) {
  final random = Random.secure();
  final sessionId = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return () {
    final channel = client.channel(
      'risuumik:active_readers',
      opts: RealtimeChannelConfig(key: sessionId),
    );
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        unawaited(
          channel.track({'session_id': sessionId, 'status': 'reading'}),
        );
      }
    });
    return () => unawaited(client.removeChannel(channel));
  };
}

/// Di-override di `main`; bawaan tidak mengirim apa pun.
final readingPresenceProvider =
    Provider<ReadingPresence>((ref) => ReadingPresence(null));
