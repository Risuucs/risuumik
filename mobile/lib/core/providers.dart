import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/auth_repository.dart';
import '../features/profile/profile.dart';
import '../features/profile/profile_repository.dart';

final supabaseClientProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>(
    (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)));

/// ID user saat ini; null berarti tamu.
final userIdProvider = StreamProvider<String?>(
    (ref) => ref.watch(authRepositoryProvider).userIdChanges());

/// Profil user yang masuk; null untuk tamu.
final profileProvider = FutureProvider.autoDispose<Profile?>((ref) async {
  final userId = await ref.watch(userIdProvider.future);
  if (userId == null) return null;
  return ref.watch(profileRepositoryProvider).fetch(userId);
});
