import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_version.dart';
import '../../core/theme.dart';

const kUpdateFallbackUrl = 'https://risuumik.my.id/tentang';
const kUpdateDownloadUrl = 'https://risuumik.my.id/api/download?arch=universal';

class AppReleaseInfo {
  const AppReleaseInfo({
    required this.version,
    this.apkUniversalUrl,
    this.changelog,
  });

  factory AppReleaseInfo.fromMap(Map<String, dynamic> map) {
    return AppReleaseInfo(
      version: map['version']?.toString() ?? '',
      apkUniversalUrl: map['apk_universal_url'] as String?,
      changelog: map['changelog'] as String?,
    );
  }

  final String version;
  final String? apkUniversalUrl;
  final String? changelog;
}

class ParsedVersion {
  const ParsedVersion({
    required this.major,
    required this.minor,
    required this.patch,
    required this.build,
  });

  final int major;
  final int minor;
  final int patch;
  final int build;
}

/// Mem-parse string versi semver seperti `1.4.1+5`, `v1.4.1`, atau `1.5.0`.
ParsedVersion? parseAppVersion(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  if (text.startsWith('v') || text.startsWith('V')) {
    text = text.substring(1).trim();
  }
  final plusParts = text.split('+');
  if (plusParts.length > 2) return null;

  final build = plusParts.length == 2 ? int.tryParse(plusParts[1].trim()) : 0;
  if (build == null || build < 0) return null;

  final coreParts = plusParts[0].trim().split('.');
  if (coreParts.isEmpty || coreParts.length > 3) return null;

  final major = int.tryParse(coreParts[0]);
  final minor = coreParts.length > 1 ? int.tryParse(coreParts[1]) : 0;
  final patch = coreParts.length > 2 ? int.tryParse(coreParts[2]) : 0;
  if (major == null || minor == null || patch == null) return null;
  if (major < 0 || minor < 0 || patch < 0) return null;

  return ParsedVersion(major: major, minor: minor, patch: patch, build: build);
}

/// Mengembalikan `true` jika [serverVersion] lebih baru daripada [currentVersion].
bool isNewerVersion(String serverVersion, String currentVersion) {
  final server = parseAppVersion(serverVersion);
  final current = parseAppVersion(currentVersion);
  if (server == null || current == null) return false;

  if (server.major != current.major) return server.major > current.major;
  if (server.minor != current.minor) return server.minor > current.minor;
  if (server.patch != current.patch) return server.patch > current.patch;
  return server.build > current.build;
}

/// URL tujuan tombol **Update Sekarang**.
String resolveUpdateUrl(AppReleaseInfo release) {
  final hasApk = (release.apkUniversalUrl ?? '').trim().isNotEmpty;
  return hasApk ? kUpdateDownloadUrl : kUpdateFallbackUrl;
}

abstract class UpdateRepository {
  Future<AppReleaseInfo?> fetchLatestRelease();
}

class SupabaseUpdateRepository implements UpdateRepository {
  const SupabaseUpdateRepository();

  @override
  Future<AppReleaseInfo?> fetchLatestRelease() async {
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from('app_releases')
          .select('version, apk_universal_url, changelog')
          .eq('is_latest', true)
          .maybeSingle();
      if (row == null) return null;
      return AppReleaseInfo.fromMap(row);
    } on Object {
      // Gagal jaringan atau Supabase belum siap di tes: diam saja.
      return null;
    }
  }
}

/// Dapat di-override di tes widget.
final updateCheckEnabledProvider = Provider<bool>((ref) => true);

final updateRepositoryProvider = Provider<UpdateRepository>(
  (ref) => const SupabaseUpdateRepository(),
);

/// Status in-memory: cek & tampilkan maksimal sekali per sesi buka aplikasi.
class UpdateCheckDoneController extends Notifier<bool> {
  @override
  bool build() => false;

  void markDone() => state = true;
}

final updateCheckDoneProvider =
    NotifierProvider<UpdateCheckDoneController, bool>(
  UpdateCheckDoneController.new,
);

/// Mengecek rilis terbaru dan menampilkan popup **Update Tersedia** sekali per sesi.
Future<void> maybeShowUpdateDialog(BuildContext context, WidgetRef ref) async {
  if (!ref.read(updateCheckEnabledProvider)) return;
  if (ref.read(updateCheckDoneProvider)) return;
  ref.read(updateCheckDoneProvider.notifier).markDone();

  AppReleaseInfo? latest;
  try {
    latest = await ref.read(updateRepositoryProvider).fetchLatestRelease();
  } on Object {
    return;
  }
  if (latest == null) return;
  final release = latest;
  if (!isNewerVersion(release.version, kAppVersion)) return;
  if (!context.mounted) return;

  final changelog = release.changelog?.trim();
  final targetUrl = resolveUpdateUrl(release);

  final shouldUpdate = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: const Key('update-available-dialog'),
      backgroundColor: AppColors.card,
      title: const Row(
        children: [
          Icon(Icons.system_update_rounded, color: AppColors.accent),
          SizedBox(width: 8),
          Text('Update Tersedia'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Versi terbaru ${release.version} tersedia (kamu memakai $kAppVersion).',
          ),
          if (changelog != null && changelog.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Catatan perubahan:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              changelog,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const Key('update-later-button'),
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Nanti'),
        ),
        FilledButton(
          key: const Key('update-now-button'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Update Sekarang'),
        ),
      ],
    ),
  );

  if (shouldUpdate == true) {
    try {
      await launchUrl(
        Uri.parse(targetUrl),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      // Abaikan bila browser/intent tidak tersedia.
    }
  }
}
