import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../profile/avatar_image.dart';
import '../profile/avatar_picker.dart';
import '../profile/avatar_repository.dart';
import '../profile/crop.dart';
import '../profile/profile.dart';
import '../profile/profile_repository.dart';
import '../profile/reading_stats.dart';
import 'auth_repository.dart';
import 'reset_repository.dart';

/// Di-override di `main` dan di tes.
final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => throw UnimplementedError('authRepositoryProvider'));

/// Factory repository lupa kata sandi agar tiap kunjungan punya klien memori baru.
final passwordResetRepositoryFactoryProvider =
    Provider<PasswordResetRepository Function()>(
  (ref) => throw UnimplementedError('passwordResetRepositoryFactoryProvider'),
);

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

/// Di-override di `main` dan di tes.
final avatarPickerProvider = Provider<AvatarPicker>(
    (ref) => throw UnimplementedError('avatarPickerProvider'));

/// Di-override di `main` dan di tes.
final avatarRepositoryProvider = Provider<AvatarRepository>(
    (ref) => throw UnimplementedError('avatarRepositoryProvider'));

/// Olah foto di isolate terpisah; di tes dijalankan langsung.
final avatarSourceProvider =
    Provider<Future<AvatarSource> Function(Uint8List)>(
        (ref) => (source) => compute(readAvatarSource, source));

final avatarProcessorProvider =
    Provider<Future<Uint8List> Function(Uint8List, Crop)>(
        (ref) => (image, crop) => compute(_cropAvatar, (image, crop)));

Uint8List _cropAvatar((Uint8List, Crop) args) => prepareAvatar(args.$1, args.$2);
