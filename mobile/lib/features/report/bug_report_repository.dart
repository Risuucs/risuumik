import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_messages.dart';

abstract class BugReportRepository {
  Future<void> send({
    required String userId,
    required String category,
    required String description,
    required String appVersion,
  });
}

/// Di-override di `main` dan di tes.
final bugReportRepositoryProvider = Provider<BugReportRepository>(
    (ref) => throw UnimplementedError('bugReportRepositoryProvider'));

/// Pilihan kategori: kode di database dan label di layar.
const kReportCategories = <({String id, String label})>[
  (id: 'bug', label: 'Bug'),
  (id: 'akun', label: 'Akun'),
  (id: 'chat', label: 'Chat'),
  (id: 'lainnya', label: 'Lainnya'),
];

/// 10-1000 karakter setelah trim, dihitung per rune seperti `length()` Postgres.
String? validateReport(String? value) {
  final length = (value ?? '').trim().runes.length;
  if (length < 10) return 'Deskripsi minimal 10 karakter.';
  if (length > 1000) return 'Deskripsi maksimal 1000 karakter.';
  return null;
}

String reportErrorMessage(Object error) {
  if (error is PostgrestException && error.message == 'laporan_batas_jam') {
    return 'Maksimal 3 laporan per jam. Coba lagi nanti.';
  }
  return authMessage(error);
}
