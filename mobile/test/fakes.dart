// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:typed_data';

import 'package:risuumik/features/comic/comic_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/app.dart';
import 'package:risuumik/core/clock.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/announcement/announcement_modal.dart';
import 'package:risuumik/features/auth/auth_repository.dart';
import 'package:risuumik/features/auth/providers.dart';
import 'package:risuumik/features/auth/reset_repository.dart';
import 'package:risuumik/features/chat/chat_controller.dart';
import 'package:risuumik/features/chat/chat_message.dart';
import 'package:risuumik/features/chat/chat_read_store.dart';
import 'package:risuumik/features/chat/chat_repository.dart';
import 'package:risuumik/features/comic/providers.dart';
import 'package:risuumik/features/moderation/ban_rules.dart';
import 'package:risuumik/features/moderation/moderation_providers.dart';
import 'package:risuumik/features/moderation/moderation_repository.dart';
import 'package:risuumik/sources/home_feed.dart';
import 'package:risuumik/sources/models.dart';
import 'package:risuumik/features/profile/avatar_image.dart';
import 'package:risuumik/features/profile/avatar_picker.dart';
import 'package:risuumik/features/profile/avatar_repository.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:risuumik/features/profile/profile_repository.dart';
import 'package:risuumik/features/profile/reading_stats.dart';
import 'package:risuumik/features/report/bug_report_repository.dart';
import 'package:risuumik/features/review/review_providers.dart';
import 'package:risuumik/features/review/review_repository.dart';
import 'package:risuumik/features/social/social.dart';
import 'package:risuumik/features/social/social_repository.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/config/source_store.dart';
import 'package:risuumik/sources/net/doh_resolver.dart';
import 'package:risuumik/sources/net/source_http.dart';
import 'package:risuumik/sources/providers.dart';

final profilA = Profile(
  username: 'risuu',
  handle: 'risuu',
  tagCode: '#4177353',
  avatarUrl: null,
  exp: 0,
  level: 1,
  streakDays: 1,
  petName: 'Risuu',
  petLevel: 1,
  petExp: 0,
  createdAt: DateTime.utc(2026, 12, 24, 17, 30),
);
final profilB = Profile(
  username: 'budi',
  handle: 'budi',
  tagCode: '#1234567',
  avatarUrl: null,
  exp: 500,
  level: 2,
  streakDays: 4,
  petName: 'Mochi',
  petLevel: 2,
  petExp: 500,
  createdAt: DateTime.utc(2026, 11, 1, 3),
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? userId}) : _userId = userId;

  String? _userId;
  final _controller = StreamController<String?>.broadcast();

  /// ID yang dipakai setelah signIn/signUp berhasil.
  String userIdOnAuth = 'u1';

  /// Hasil signUp: true = ada sesi.
  bool signUpHasSession = true;

  /// Bila diisi, signIn/signUp/signOut melempar ini.
  Object? error;

  /// Bila diisi, signIn/signUp menunggu sampai selesai.
  Completer<void>? gate;

  final signInCalls = <({String email, String password})>[];
  final signUpCalls =
      <({String username, String email, String password})>[];
  int signOutCalls = 0;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<String?> userIdChanges() => _controller.stream;

  void _set(String? id) {
    _userId = id;
    _controller.add(id);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls.add((email: email, password: password));
    await gate?.future;
    if (error != null) throw error!;
    _set(userIdOnAuth);
  }

  @override
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    signUpCalls.add((username: username, email: email, password: password));
    await gate?.future;
    if (error != null) throw error!;
    if (signUpHasSession) _set(userIdOnAuth);
    return signUpHasSession;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _set(null); // sesi lokal hilang lebih dulu
    if (error != null) throw error!;
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([Map<String, Profile>? profiles])
      : profiles = profiles ?? {'u1': profilA, 'u2': profilB};

  final Map<String, Profile> profiles;

  /// Bila diisi, fetch melempar ini.
  Object? error;

  /// Bila diisi, semua update* melempar ini.
  Object? updateError;

  /// Bila diisi, semua update* menunggu sampai selesai.
  Completer<void>? updateGate;

  /// Catatan panggilan update*: (kolom, userId, nilai).
  final updateCalls = <({String column, String userId, String value})>[];

  @override
  Future<Profile> fetch(String userId) async {
    if (error != null) throw error!;
    return profiles[userId] ?? (throw StateError('profil $userId tidak ada'));
  }

  @override
  Future<void> updateIdentity(String userId,
      {required String username, required String handle}) async {
    updateCalls.add((column: 'username', userId: userId, value: username));
    updateCalls.add((column: 'handle', userId: userId, value: handle));
    await updateGate?.future;
    if (updateError != null) throw updateError!;
    profiles[userId] =
        profiles[userId]!.copyWith(username: username, handle: handle);
  }

  @override
  Future<void> updatePetName(String userId, String petName) =>
      _update('pet_name', userId, petName, (p) => p.copyWith(petName: petName));

  @override
  Future<void> updateAvatarUrl(String userId, String url) =>
      _update('avatar_url', userId, url, (p) => p.copyWith(avatarUrl: url));

  Future<void> _update(String column, String userId, String value,
      Profile Function(Profile) change) async {
    updateCalls.add((column: column, userId: userId, value: value));
    await updateGate?.future;
    if (updateError != null) throw updateError!;
    profiles[userId] = change(profiles[userId]!);
  }
}

class FakeAvatarPicker implements AvatarPicker {
  FakeAvatarPicker(this.bytes);

  /// null = user membatalkan.
  final Uint8List? bytes;

  @override
  Future<Uint8List?> pick() async => bytes;
}

class FakeAvatarRepository implements AvatarRepository {
  /// Bila diisi, upload melempar ini.
  Object? error;

  final calls = <({String userId, Uint8List jpeg})>[];

  @override
  Future<String> upload(String userId, Uint8List jpeg) async {
    if (error != null) throw error!;
    calls.add((userId: userId, jpeg: jpeg));
    return 'https://example.invalid/$userId/avatar.jpg?v=${calls.length}';
  }
}

/// Pesan uji; [menit] menentukan urutan.
ChatMessage pesan(String id, int menit, {String userId = 'u2'}) => ChatMessage(
      id: id,
      userId: userId,
      content: 'isi $id',
      createdAt: DateTime.utc(2026, 12, 25, 1, menit),
      author: ChatAuthor(username: userId == 'u1' ? 'risuu' : 'budi'),
    );

/// Pesan uji dari penulis bernomor, untuk tautan profil.
ChatMessage pesanBernomor(String id, String tag) => ChatMessage(
      id: id,
      userId: 'u2',
      content: 'isi $id',
      createdAt: DateTime.utc(2026, 12, 25, 1),
      author: ChatAuthor(username: 'budi', tagCode: tag),
    );

class FakeChatRepository implements ChatRepository {
  final messages = <ChatMessage>[];
  final _controller = StreamController<ChatEvent>.broadcast();

  /// Bila diisi, fetchRecent menunggu sampai selesai.
  Completer<void>? fetchGate;
  Object? fetchError;
  Object? sendError;

  /// Bila diisi, send menunggu sampai selesai.
  Completer<void>? sendGate;

  final sendCalls = <({String userId, String content})>[];
  final deleteCalls = <String>[];
  int fetchCalls = 0;

  void emit(ChatEvent event) => _controller.add(event);

  @override
  Future<List<ChatMessage>> fetchRecent() async {
    fetchCalls++;
    // Isi diambil saat permintaan dimulai, seperti server.
    final snapshot = List.of(messages);
    await fetchGate?.future;
    if (fetchError != null) throw fetchError!;
    return snapshot;
  }

  @override
  Future<ChatMessage?> fetchById(String id) async =>
      messages.where((m) => m.id == id).firstOrNull;

  @override
  Stream<ChatEvent> events() => _controller.stream;

  @override
  Future<void> send(String userId, String content) async {
    sendCalls.add((userId: userId, content: content));
    await sendGate?.future;
    if (sendError != null) throw sendError!;
  }

  @override
  Future<void> delete(String id) async {
    deleteCalls.add(id);
    messages.removeWhere((m) => m.id == id);
  }
}

class FakeChatReadStore implements ChatReadStore {
  final values = <String, DateTime>{};

  @override
  Future<DateTime?> lastRead(String userId) async => values[userId];

  @override
  Future<void> setLastRead(String userId, DateTime value) async {
    values[userId] = value;
  }
}

class FakeBugReportRepository implements BugReportRepository {
  /// Bila diisi, send melempar ini.
  Object? error;

  /// Bila diisi, send menunggu sampai selesai.
  Completer<void>? gate;

  final calls = <({
    String userId,
    String category,
    String description,
    String appVersion
  })>[];

  @override
  Future<void> send({
    required String userId,
    required String category,
    required String description,
    required String appVersion,
  }) async {
    calls.add((
      userId: userId,
      category: category,
      description: description,
      appVersion: appVersion
    ));
    await gate?.future;
    if (error != null) throw error!;
  }
}

class FakeSourceStore implements SourceStore {
  final configs = <String, SourceConfig>{};
  final disabled = <String>{};
  DohMode mode = DohMode.cloudflare;

  @override
  Future<List<SourceConfig>> load() async => configs.values.toList();

  @override
  Future<void> save(SourceConfig config) async {
    if (config.id == 'mangadex') {
      throw const ConfigError('ID "mangadex" sudah dipakai sumber bawaan.');
    }
    configs[config.id] = config;
  }

  @override
  Future<void> remove(String id) async {
    configs.remove(id);
    disabled.remove(id);
  }

  @override
  Future<Set<String>> disabledIds() async => Set.of(disabled);

  @override
  Future<void> setEnabled(String id, bool on) async {
    if (on) {
      disabled.remove(id);
    } else {
      disabled.add(id);
    }
  }

  @override
  Future<DohMode> dohMode() async => mode;

  @override
  Future<void> setDohMode(DohMode m) async => mode = m;
}

/// Hanya riwayat; dipakai layar yang memuat Beranda.
class FakeComicRepository extends Fake implements ComicRepository {
  FakeComicRepository([this.entries = const []]);

  final List<HistoryEntry> entries;

  @override
  Future<List<HistoryEntry>> history(String userId) async => entries;
}

class FakeReviewRepository implements ReviewRepository {
  MyReview? own;
  List<PublicReview> reviews = [];
  int totalDownloads = 1234;
  bool awardOnSubmit = false;
  int deleteMineCalls = 0;
  Object? summaryError;
  Object? listError;
  Object? submitError;
  Object? deleteError;
  final submitted = <MyReview>[];

  @override
  Future<ReviewSummary> summary() async {
    if (summaryError != null) throw summaryError!;
    return (average: 5.0, count: 2, totalDownloads: totalDownloads);
  }

  @override
  Future<List<PublicReview>> listReviews({int limit = kReviewListLimit}) async {
    if (listError != null) throw listError!;
    return List.of(reviews);
  }

  @override
  Future<MyReview?> mine() async => own;

  @override
  Future<bool> submit(int rating, String comment) async {
    if (submitError != null) throw submitError!;
    own = (rating: rating, comment: comment);
    submitted.add(own!);
    final awarded = awardOnSubmit;
    awardOnSubmit = false;
    return awarded;
  }

  @override
  Future<void> deleteMine() async {
    if (deleteError != null) throw deleteError!;
    deleteMineCalls++;
    own = null;
  }
}

class FakeSocialRepository implements SocialRepository {
  final profiles = <int, PublicProfile>{};
  List<Member> members = [];

  /// Bila diisi, menggantikan [members] untuk pencarian.
  Future<List<Member>> Function(String query)? onSearch;

  /// Bila diisi, follow/unfollow melempar ini.
  Object? followFailure;

  final searchCalls = <String>[];
  final profileCalls = <int>[];
  final connectionCalls = <({ConnectionKind kind, int offset})>[];
  final followCalls = <({String action, String from, String to})>[];

  @override
  Future<PublicProfile?> profileByNumber(int number) async {
    profileCalls.add(number);
    return profiles[number];
  }

  @override
  Future<ReadingStats> publicStats(String userId) async =>
      const ReadingStats(chapters: 7, comics: 3, minutes: 42);

  @override
  Future<List<Member>> search(String query) async {
    searchCalls.add(query);
    return onSearch != null ? onSearch!(query) : List.of(members);
  }

  @override
  Future<List<Member>> connections(
      String userId, ConnectionKind kind, int offset) async {
    connectionCalls.add((kind: kind, offset: offset));
    return members.skip(offset).take(kConnectionPage).toList();
  }

  @override
  Future<void> follow(String followerId, String followingId) async {
    followCalls.add((action: 'follow', from: followerId, to: followingId));
    if (followFailure != null) throw followFailure!;
  }

  @override
  Future<void> unfollow(String followerId, String followingId) async {
    followCalls.add((action: 'unfollow', from: followerId, to: followingId));
    if (followFailure != null) throw followFailure!;
  }
}

class FakePasswordResetRepository implements PasswordResetRepository {
  Object? sendError;
  Object? verifyError;
  Object? updateError;

  final sendCalls = <String>[];
  final verifyCalls = <({String email, String token})>[];
  final updateCalls = <String>[];
  int signOutGlobalCalls = 0;
  int disposeCalls = 0;

  @override
  Future<void> sendOtp(String email) async {
    sendCalls.add(email);
    if (sendError != null) throw sendError!;
  }

  @override
  Future<void> verifyOtp({required String email, required String token}) async {
    verifyCalls.add((email: email, token: token));
    if (verifyError != null) throw verifyError!;
  }

  @override
  Future<void> updatePassword(String password) async {
    updateCalls.add(password);
    if (updateError != null) throw updateError!;
  }

  @override
  Future<void> signOutGlobal() async {
    signOutGlobalCalls++;
  }

  @override
  void dispose() {
    disposeCalls++;
  }
}

class FakeModerationRepository implements ModerationRepository {
  BanStatus? banStatus;
  List<AdminUser> users = [];
  List<ModerationLog> logs = [];
  Object? searchError;
  Object? logsError;
  Object? deleteMessageError;
  Object? deleteCommentError;
  Object? deleteReviewError;

  final searchCalls = <({String query, int limit, bool bannedOnly})>[];
  final expCalls = <({String targetId, int delta, String? reason})>[];
  final banCalls = <({String targetId, int? hours, String? reason})>[];
  final unbanCalls = <({String targetId, String? reason})>[];
  final deletedMessages = <String>[];
  final deletedComments = <String>[];
  final deletedReviews = <String>[];

  @override
  Future<BanStatus?> myBanStatus() async => banStatus;

  @override
  Future<List<AdminUser>> searchUsers({
    String query = '',
    int limit = kAdminUserLimit,
    bool bannedOnly = false,
  }) async {
    searchCalls.add((query: query, limit: limit, bannedOnly: bannedOnly));
    if (searchError != null) throw searchError!;
    return users.where((u) {
      if (bannedOnly && !u.isBanned) return false;
      if (query.isEmpty) return true;
      final q = query.toLowerCase();
      return u.username.toLowerCase().contains(q) ||
          u.tagCode.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<void> adjustExp({
    required String targetId,
    required int delta,
    String? reason,
  }) async {
    expCalls.add((targetId: targetId, delta: delta, reason: reason));
  }

  @override
  Future<void> banUser({
    required String targetId,
    int? hours,
    String? reason,
  }) async {
    banCalls.add((targetId: targetId, hours: hours, reason: reason));
  }

  @override
  Future<void> unbanUser({
    required String targetId,
    String? reason,
  }) async {
    unbanCalls.add((targetId: targetId, reason: reason));
  }

  @override
  Future<void> deleteMessage(String messageId, {String? reason}) async {
    deletedMessages.add(messageId);
    if (deleteMessageError != null) throw deleteMessageError!;
  }

  @override
  Future<void> deleteComment(String commentId, {String? reason}) async {
    deletedComments.add(commentId);
    if (deleteCommentError != null) throw deleteCommentError!;
  }

  @override
  Future<void> deleteReview(String reviewId, {String? reason}) async {
    deletedReviews.add(reviewId);
    if (deleteReviewError != null) throw deleteReviewError!;
  }

  @override
  Future<List<ModerationLog>> listLogs({int limit = kAdminLogLimit}) async {
    if (logsError != null) throw logsError!;
    return List.of(logs);
  }
}

Widget buildTestApp(FakeAuthRepository auth, FakeProfileRepository profile,
    {DateTime? now,
    bool showAnnouncement = false,
    FakePasswordResetRepository? resetRepo,
    FakeModerationRepository? moderation,
    FakeReviewRepository? review,
    FakeAvatarPicker? picker,
    FakeAvatarRepository? avatar,
    ReadingStatsRepository? stats,
    FakeSocialRepository? social,
    FakeChatRepository? chat,
    FakeChatReadStore? readStore,
    FakeBugReportRepository? report,
    SourceStore? sourceStore,
    SourceHttp? sourceHttp,
    FakeComicRepository? comic}) {
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: [
      if (now != null) nowProvider.overrideWithValue(now),
      announcementEnabledProvider.overrideWithValue(showAnnouncement),
      authRepositoryProvider.overrideWithValue(auth),
      passwordResetRepositoryFactoryProvider.overrideWithValue(
        () => resetRepo ?? FakePasswordResetRepository(),
      ),
      moderationRepositoryProvider
          .overrideWithValue(moderation ?? FakeModerationRepository()),
      comicRepositoryProvider
          .overrideWithValue(comic ?? FakeComicRepository()),
      reviewRepositoryProvider
          .overrideWithValue(review ?? FakeReviewRepository()),
      profileRepositoryProvider.overrideWithValue(profile),
      socialRepositoryProvider
          .overrideWithValue(social ?? FakeSocialRepository()),
      if (stats != null)
        readingStatsRepositoryProvider.overrideWithValue(stats),
      avatarPickerProvider
          .overrideWithValue(picker ?? FakeAvatarPicker(null)),
      avatarRepositoryProvider
          .overrideWithValue(avatar ?? FakeAvatarRepository()),
      chatRepositoryProvider.overrideWithValue(chat ?? FakeChatRepository()),
      chatReadStoreProvider
          .overrideWithValue(readStore ?? FakeChatReadStore()),
      bugReportRepositoryProvider
          .overrideWithValue(report ?? FakeBugReportRepository()),
      // Beranda tidak boleh memanggil jaringan di tes.
      homeComicsProvider.overrideWith(
        (ref) async => (popular: <ComicSummary>[], latest: <ComicSummary>[]),
      ),
      homeSpotlightProvider.overrideWith(
        (ref) async => const HomeFeedResult(items: []),
      ),
      homeRankingProvider.overrideWith(
        (ref, _) async => const HomeFeedResult(items: []),
      ),
      sourceStoreProvider.overrideWithValue(sourceStore ?? FakeSourceStore()),
      if (sourceHttp != null) sourceHttpProvider.overrideWithValue(sourceHttp),
      supabaseUrlProvider.overrideWithValue('https://example.supabase.co'),
      // Tanpa isolate: `compute` tidak selesai di dalam fake async.
      avatarSourceProvider
          .overrideWithValue((source) async => readAvatarSource(source)),
      avatarProcessorProvider.overrideWithValue(
          (image, crop) async => prepareAvatar(image, crop)),
    ],
    child: const RisuuMikApp(),
  );
}

Future<void> bukaTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(BottomBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// Keluar lewat ikon pengaturan di tab Profil.
Future<void> keluarLewatPengaturan(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('pengaturan')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Keluar'));
  await tester.pumpAndSettle();
}
