import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/providers.dart';
import 'ban_rules.dart';
import 'ban_widgets.dart';
import 'moderation_repository.dart';

/// Di-override di `main` dan di tes.
final moderationRepositoryProvider = Provider<ModerationRepository>(
  (ref) => throw UnimplementedError('moderationRepositoryProvider'),
);

/// Status blokir aktif akun; mengembalikan null jika normal atau gagal dicek.
final myBanStatusProvider =
    FutureProvider.autoDispose.family<BanStatus?, String>((ref, userId) async {
  try {
    return await ref.watch(moderationRepositoryProvider).myBanStatus();
  } catch (_) {
    return null;
  }
});

/// Hanya untuk menampilkan tombol/aksi moderasi; izin sebenarnya diperiksa database.
final isDeveloperProvider = Provider.autoDispose<bool>((ref) {
  final userId = ref.watch(userIdProvider).value;
  if (userId == null) return false;
  return ref.watch(profileProvider(userId)).value?.isDeveloper ?? false;
});

/// Jika [error] berasal dari blokir (`akun_diblokir`), muat status terbaru,
/// perbarui provider, tampilkan dialog blokir, dan kembalikan true.
Future<bool> handleBannedError(
  BuildContext context,
  WidgetRef ref,
  String userId,
  Object error,
) async {
  if (!isBannedError(error)) return false;
  BanStatus? latest;
  try {
    latest = await ref.read(moderationRepositoryProvider).myBanStatus();
  } catch (_) {
    latest = null;
  }
  final cached = ref.read(myBanStatusProvider(userId)).value;
  ref.invalidate(myBanStatusProvider(userId));
  final status = latest ?? cached ?? const BanStatus.unknown();
  if (context.mounted) {
    await showBannedDialog(context, status);
  }
  return true;
}
