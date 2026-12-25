import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../profile/profile.dart';
import '../profile/profile_repository.dart';
import '../profile/reading_stats.dart';
import 'auth_repository.dart';

/// Di-override di `main` dan di tes.
final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => throw UnimplementedError('authRepositoryProvider'));

/// Di-override di `main` dan di tes.
final profileRepositoryProvider = Provider<ProfileRepository>(
    (ref) => throw UnimplementedError('profileRepositoryProvider'));

/// ID user saat ini; null berarti tamu. Nilai awal dari `currentUserId`.
final userIdProvider = StreamProvider<String?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUserId;
  yield* repo.userIdChanges();
});

final profileProvider =
    FutureProvider.autoDispose.family<Profile, String>((ref, userId) {
  return ref.watch(profileRepositoryProvider).fetch(userId);
});

final readingStatsRepositoryProvider = Provider<ReadingStatsRepository>(
    (ref) => const PlaceholderReadingStatsRepository());

final readingStatsProvider =
    FutureProvider.autoDispose.family<ReadingStats, String>((ref, userId) {
  return ref.watch(readingStatsRepositoryProvider).fetch(userId);
});
