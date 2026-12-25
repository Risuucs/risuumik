import 'package:supabase_flutter/supabase_flutter.dart';

import 'bug_report_repository.dart';

class SupabaseBugReportRepository implements BugReportRepository {
  SupabaseBugReportRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> send({
    required String userId,
    required String category,
    required String description,
    required String appVersion,
  }) async {
    // Tanpa `.select()`: klien tidak boleh membaca tabel ini.
    await _client.from('bug_reports').insert({
      'user_id': userId,
      'category': category,
      'description': description,
      'app_version': appVersion,
    });
  }
}
