import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Waktu sekarang; di tes di-override agar hasilnya tetap.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());
