import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Waktu sekarang; dibaca ulang saat app kembali ke depan. Di-override di tes.
final nowProvider = Provider<DateTime>((ref) {
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
  return DateTime.now();
});
