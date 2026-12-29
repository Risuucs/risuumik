import 'package:supabase_flutter/supabase_flutter.dart';

import 'ban_rules.dart';

const kAdminUserLimit = 50;
const kAdminLogLimit = 100;

class AdminUser {
  const AdminUser({
    required this.id,
    required this.username,
    required this.tagCode,
    required this.avatarUrl,
    required this.exp,
    required this.level,
    required this.isDeveloper,
    required this.isBanned,
    required this.bannedUntil,
    required this.banReason,
    this.handle = '',
  });

  factory AdminUser.fromMap(Map<String, dynamic> map) => AdminUser(
        id: map['id'] as String,
        username: map['username'] as String,
        handle: map['handle'] as String? ?? '',
        tagCode: map['tag_code'] as String? ?? '',
        avatarUrl: map['avatar_url'] as String?,
        exp: (map['exp'] as num?)?.toInt() ?? 0,
        level: (map['level'] as num?)?.toInt() ?? 1,
        isDeveloper: map['is_developer'] as bool? ?? false,
        isBanned: map['is_banned'] as bool? ?? false,
        bannedUntil: map['banned_until'] == null
            ? null
            : DateTime.parse(map['banned_until'] as String).toUtc(),
        banReason: map['ban_reason'] as String?,
      );

  final String id;
  final String username;
  final String handle;
  final String tagCode;
  final String? avatarUrl;
  final int exp;
  final int level;
  final bool isDeveloper;
  final bool isBanned;
  final DateTime? bannedUntil;
  final String? banReason;

  String get handleTag => handle.isEmpty ? tagCode : '@$handle $tagCode';
}

class ModerationLog {
  const ModerationLog({
    required this.id,
    required this.action,
    required this.amount,
    required this.refId,
    required this.reason,
    required this.createdAt,
    required this.actorName,
    required this.targetName,
  });

  factory ModerationLog.fromMap(Map<String, dynamic> map) => ModerationLog(
        id: (map['id'] as num).toInt(),
        action: map['action'] as String,
        amount: (map['amount'] as num?)?.toInt(),
        refId: map['ref_id'] as String?,
        reason: map['reason'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
        actorName: map['actor_name'] as String?,
        targetName: map['target_name'] as String?,
      );

  final int id;
  final String action;
  final int? amount;
  final String? refId;
  final String? reason;
  final DateTime createdAt;
  final String? actorName;
  final String? targetName;
}

abstract class ModerationRepository {
  /// Mengembalikan status blokir aktif akun saat ini, atau null jika tidak diblokir.
  Future<BanStatus?> myBanStatus();

  Future<List<AdminUser>> searchUsers({
    String query = '',
    int limit = kAdminUserLimit,
    bool bannedOnly = false,
  });

  Future<void> adjustExp({
    required String targetId,
    required int delta,
    String? reason,
  });

  Future<void> banUser({
    required String targetId,
    int? hours,
    String? reason,
  });

  Future<void> unbanUser({
    required String targetId,
    String? reason,
  });

  Future<void> deleteMessage(String messageId, {String? reason});
  Future<void> deleteComment(String commentId, {String? reason});
  Future<void> deleteReview(String reviewId, {String? reason});

  Future<List<ModerationLog>> listLogs({int limit = kAdminLogLimit});
}

class SupabaseModerationRepository implements ModerationRepository {
  SupabaseModerationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<BanStatus?> myBanStatus() async {
    final rows = await _client.rpc<List<dynamic>>('my_ban_status');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    final banned = row['is_banned'] as bool? ?? false;
    if (!banned) return null;
    final untilRaw = row['banned_until'] as String?;
    return BanStatus(
      until: untilRaw == null ? null : DateTime.parse(untilRaw).toUtc(),
      reason: row['reason'] as String?,
    );
  }

  @override
  Future<List<AdminUser>> searchUsers({
    String query = '',
    int limit = kAdminUserLimit,
    bool bannedOnly = false,
  }) async {
    final rows = await _client.rpc<List<dynamic>>(
      'admin_search_users',
      params: {
        'p_query': query,
        'p_limit': limit,
        'p_banned_only': bannedOnly,
      },
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(AdminUser.fromMap)
        .toList();
  }

  @override
  Future<void> adjustExp({
    required String targetId,
    required int delta,
    String? reason,
  }) async {
    await _client.rpc<dynamic>(
      'admin_adjust_exp',
      params: {
        'p_target_id': targetId,
        'p_delta': delta,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> banUser({
    required String targetId,
    int? hours,
    String? reason,
  }) async {
    await _client.rpc<void>(
      'admin_ban_user',
      params: {
        'p_target_id': targetId,
        'p_hours': hours,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> unbanUser({
    required String targetId,
    String? reason,
  }) async {
    await _client.rpc<void>(
      'admin_unban_user',
      params: {
        'p_target_id': targetId,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> deleteMessage(String messageId, {String? reason}) async {
    await _client.rpc<void>(
      'admin_delete_message',
      params: {
        'p_message_id': messageId,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> deleteComment(String commentId, {String? reason}) async {
    await _client.rpc<void>(
      'admin_delete_comment',
      params: {
        'p_comment_id': commentId,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> deleteReview(String reviewId, {String? reason}) async {
    await _client.rpc<void>(
      'admin_delete_review',
      params: {
        'p_review_id': reviewId,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<List<ModerationLog>> listLogs({int limit = kAdminLogLimit}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'admin_list_logs',
      params: {'p_limit': limit},
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(ModerationLog.fromMap)
        .toList();
  }
}
