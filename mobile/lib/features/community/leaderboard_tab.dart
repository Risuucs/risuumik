import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../core/ui/user_avatar.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_messages.dart';
import '../level/title_badge.dart';
import '../social/social.dart';

const kLeaderboardInitialLimit = 15;
const kLeaderboardPageSize = 12;

/// Baris peringkat leaderboard dari RPC `get_exp_leaderboard` / `get_my_leaderboard_rank`.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.handle,
    required this.tagCode,
    required this.avatarUrl,
    required this.level,
    required this.exp,
    required this.isDeveloper,
  });

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) {
    final rawRank = map['rank'];
    final rank = rawRank is num
        ? rawRank.toInt()
        : int.tryParse(rawRank?.toString() ?? '') ?? 0;
    final rawLevel = map['level'];
    final level = rawLevel is num ? rawLevel.toInt() : 1;
    final rawExp = map['exp'];
    final exp = rawExp is num ? rawExp.toInt() : 0;
    return LeaderboardEntry(
      rank: rank,
      userId: map['user_id']?.toString() ?? '',
      username: map['username']?.toString() ?? 'Pembaca',
      handle: map['handle']?.toString() ?? '',
      tagCode: map['tag_code']?.toString() ?? '',
      avatarUrl: map['avatar_url'] as String?,
      level: level,
      exp: exp,
      isDeveloper: map['is_developer'] == true,
    );
  }

  final int rank;
  final String userId;
  final String username;
  final String handle;
  final String tagCode;
  final String? avatarUrl;
  final int level;
  final int exp;
  final bool isDeveloper;
}

/// Format angka EXP dengan pemisah ribuan titik (gaya Indonesia).
String formatExp(int exp) {
  final safe = exp < 0 ? 0 : exp;
  final digits = safe.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

abstract class LeaderboardRepository {
  Future<List<LeaderboardEntry>> fetch({
    int limit = kLeaderboardInitialLimit,
    int offset = 0,
    bool includeDev = false,
  });

  Future<LeaderboardEntry?> fetchMyRank({bool includeDev = false});
}

class SupabaseLeaderboardRepository implements LeaderboardRepository {
  SupabaseLeaderboardRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _db => _client ?? Supabase.instance.client;

  @override
  Future<List<LeaderboardEntry>> fetch({
    int limit = kLeaderboardInitialLimit,
    int offset = 0,
    bool includeDev = false,
  }) async {
    final rows = await _db.rpc<List<dynamic>>(
      'get_exp_leaderboard',
      params: {
        'p_limit': limit.clamp(1, 50).toInt(),
        'p_offset': offset < 0 ? 0 : offset,
        'p_include_dev': includeDev,
      },
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(LeaderboardEntry.fromMap)
        .toList();
  }

  @override
  Future<LeaderboardEntry?> fetchMyRank({bool includeDev = false}) async {
    final rows = await _db.rpc<List<dynamic>>(
      'get_my_leaderboard_rank',
      params: {'p_include_dev': includeDev},
    );
    if (rows.isEmpty) return null;
    return LeaderboardEntry.fromMap(rows.first as Map<String, dynamic>);
  }
}

/// Dapat di-override di tes widget tanpa harus mengubah `main.dart`.
final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => SupabaseLeaderboardRepository(),
);

/// Tab Leaderboard Top EXP: Podium Top 3, daftar peringkat 4+, dan bar `KAMU`.
class LeaderboardTab extends ConsumerStatefulWidget {
  const LeaderboardTab({super.key, required this.viewerId});

  final String? viewerId;

  @override
  ConsumerState<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends ConsumerState<LeaderboardTab>
    with AutomaticKeepAliveClientMixin {
  final List<LeaderboardEntry> _entries = [];
  LeaderboardEntry? _myRank;
  var _loading = true;
  var _loadingMore = false;
  var _hasMore = false;
  var _failed = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant LeaderboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewerId != widget.viewerId) {
      _loadMyRank();
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final repo = ref.read(leaderboardRepositoryProvider);
    try {
      final list = await repo.fetch(
        limit: kLeaderboardInitialLimit,
        offset: 0,
        includeDev: false,
      );
      if (!mounted) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(list);
        _hasMore = list.length == kLeaderboardInitialLimit;
        _loading = false;
        _failed = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
    await _loadMyRank();
  }

  Future<void> _loadMyRank() async {
    if (widget.viewerId == null) {
      if (mounted) setState(() => _myRank = null);
      return;
    }
    try {
      final mine = await ref
          .read(leaderboardRepositoryProvider)
          .fetchMyRank(includeDev: false);
      if (!mounted) return;
      setState(() => _myRank = mine);
    } on Object {
      // Abaikan kegagalan bar posisi saya agar podium tetap tampil.
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() {
      _loadingMore = true;
      _failed = false;
    });
    try {
      final more = await ref.read(leaderboardRepositoryProvider).fetch(
            limit: kLeaderboardPageSize,
            offset: _entries.length,
            includeDev: false,
          );
      if (!mounted) return;
      final seen = _entries.map((e) => e.userId).toSet();
      setState(() {
        for (final entry in more) {
          if (seen.add(entry.userId)) _entries.add(entry);
        }
        _hasMore = more.length == kLeaderboardPageSize;
        _loadingMore = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _failed = true;
      });
    }
  }

  void _openProfile(LeaderboardEntry entry) {
    final href = profileHref(entry.tagCode);
    if (href != null) context.push(href);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final baseUrl = ref.watch(supabaseUrlProvider);
    final viewerId = widget.viewerId;
    final myRank = _myRank;

    final top3 = _entries.take(3).toList();
    final rank1 = top3.isNotEmpty ? top3[0] : null;
    final rank2 = top3.length > 1 ? top3[1] : null;
    final rank3 = top3.length > 2 ? top3[2] : null;
    final rest = _entries.length > 3 ? _entries.sublist(3) : const <LeaderboardEntry>[];

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                const Text(
                  'Top EXP Sepanjang Masa',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Peringkat pembaca berdasarkan total EXP. Akun Developer tidak memakan podium.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_failed && _entries.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'Gagal memuat leaderboard. Periksa koneksi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _refresh,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'Belum ada data peringkat member.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: rank2 != null
                            ? _PodiumCard(
                                entry: rank2,
                                baseUrl: baseUrl,
                                isMe: viewerId == rank2.userId,
                                onTap: () => _openProfile(rank2),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: rank1 != null
                            ? _PodiumCard(
                                entry: rank1,
                                baseUrl: baseUrl,
                                isMe: viewerId == rank1.userId,
                                onTap: () => _openProfile(rank1),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: rank3 != null
                            ? _PodiumCard(
                                entry: rank3,
                                baseUrl: baseUrl,
                                isMe: viewerId == rank3.userId,
                                onTap: () => _openProfile(rank3),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  if (rest.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (final entry in rest)
                      _LeaderboardRow(
                        key: ValueKey(entry.userId),
                        entry: entry,
                        baseUrl: baseUrl,
                        isMe: viewerId == entry.userId,
                        onTap: () => _openProfile(entry),
                      ),
                  ],
                  if (_failed)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Gagal memuat halaman berikutnya.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ),
                  if (_hasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: OutlinedButton(
                          onPressed: _loadingMore ? null : _loadMore,
                          child: Text(
                            _loadingMore
                                ? 'Memuat...'
                                : 'Muat $kLeaderboardPageSize lagi',
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (viewerId != null && myRank != null)
          _StickyMyRankBar(
            entry: myRank,
            baseUrl: baseUrl,
            onTap: () => _openProfile(myRank),
          ),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.entry,
    required this.baseUrl,
    required this.isMe,
    required this.onTap,
  });

  final LeaderboardEntry entry;
  final String baseUrl;
  final bool isMe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isFirst = entry.rank == 1;
    final isSecond = entry.rank == 2;
    final accentColor = isFirst
        ? AppColors.star
        : isSecond
            ? const Color(0xFFCBD5E1)
            : const Color(0xFFD97706);
    final badgeTextColor = (isFirst || isSecond) ? AppColors.background : Colors.white;
    final topPadding = isFirst ? 16.0 : 12.0;
    final bottomPadding = isFirst ? 16.0 : 12.0;
    final marginTop = isFirst
        ? 0.0
        : isSecond
            ? 14.0
            : 24.0;

    return Padding(
      padding: EdgeInsets.only(top: marginTop),
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(6, topPadding, 6, bottomPadding),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(kCardRadius),
            border: Border.all(
              color: isMe ? AppColors.accent : accentColor.withValues(alpha: 0.65),
              width: isMe ? 1.8 : 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isFirst) ...[
                      Icon(Icons.emoji_events, size: 12, color: badgeTextColor),
                      const SizedBox(width: 2),
                    ],
                    Text(
                      '#${entry.rank}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: badgeTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              UserAvatar(
                name: entry.username,
                url: safeAvatarUrl(entry.avatarUrl, baseUrl),
                size: isFirst ? 56 : 44,
              ),
              const SizedBox(height: 8),
              Text(
                entry.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              Text(
                '@${entry.handle} ${entry.tagCode}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
              const SizedBox(height: 4),
              TitleBadge(level: entry.level, isDeveloper: entry.isDeveloper),
              const SizedBox(height: 6),
              Text(
                'Lv. ${entry.level}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              Text(
                '${formatExp(entry.exp)} EXP',
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    super.key,
    required this.entry,
    required this.baseUrl,
    required this.isMe,
    required this.onTap,
  });

  final LeaderboardEntry entry;
  final String baseUrl;
  final bool isMe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(
          color: isMe ? AppColors.accent : AppColors.border,
          width: isMe ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '#${entry.rank}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              UserAvatar(
                name: entry.username,
                url: safeAvatarUrl(entry.avatarUrl, baseUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    TitleBadge(
                      level: entry.level,
                      isDeveloper: entry.isDeveloper,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${entry.handle} ${entry.tagCode}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Lv. ${entry.level}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                  Text(
                    '${formatExp(entry.exp)} EXP',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StickyMyRankBar extends StatelessWidget {
  const _StickyMyRankBar({
    required this.entry,
    required this.baseUrl,
    required this.onTap,
  });

  final LeaderboardEntry entry;
  final String baseUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardRaised,
          border: Border(top: BorderSide(color: AppColors.accent, width: 1.2)),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'KAMU',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '#${entry.rank}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                UserAvatar(
                  name: entry.username,
                  url: safeAvatarUrl(entry.avatarUrl, baseUrl),
                  size: 32,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '@${entry.handle} ${entry.tagCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lv. ${entry.level}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                    Text(
                      '${formatExp(entry.exp)} EXP',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
