import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/config_error_app.dart';
import 'features/auth/providers.dart';
import 'features/auth/reset_repository.dart';
import 'features/auth/supabase_auth_repository.dart';
import 'features/moderation/moderation_providers.dart';
import 'features/moderation/moderation_repository.dart';
import 'features/comic/comic_repository.dart';
import 'features/comic/download_store.dart';
import 'features/comic/downloads.dart';
import 'features/comic/presence.dart';
import 'features/comic/providers.dart';
import 'features/review/review_providers.dart';
import 'features/review/review_repository.dart';
import 'features/chat/chat_controller.dart';
import 'features/chat/chat_read_store.dart';
import 'features/chat/supabase_chat_repository.dart';
import 'features/profile/avatar_picker.dart';
import 'features/profile/reading_stats.dart';
import 'features/profile/supabase_avatar_repository.dart';
import 'features/profile/supabase_profile_repository.dart';
import 'features/report/bug_report_repository.dart';
import 'features/report/supabase_bug_report_repository.dart';
import 'features/social/social_repository.dart';
import 'sources/config/source_store.dart';
import 'sources/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const config = AppConfig.fromEnvironment;
  final problem = config.problem;
  if (problem != null) {
    runApp(ConfigErrorApp(message: problem));
    return;
  }
  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.publishableKey,
  );
  final client = Supabase.instance.client;
  final stats = SupabaseReadingStatsRepository(client);
  runApp(ProviderScope(
    // Tanpa retry otomatis agar tombol "Coba lagi" tampil saat gagal.
    retry: (retryCount, error) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(SupabaseAuthRepository(client)),
      passwordResetRepositoryFactoryProvider.overrideWithValue(
        () => SupabasePasswordResetRepository.fromConfig(config),
      ),
      moderationRepositoryProvider
          .overrideWithValue(SupabaseModerationRepository(client)),
      profileRepositoryProvider
          .overrideWithValue(SupabaseProfileRepository(client)),
      avatarPickerProvider.overrideWithValue(ImagePickerAvatarPicker()),
      avatarRepositoryProvider
          .overrideWithValue(SupabaseAvatarRepository(client)),
      chatRepositoryProvider.overrideWithValue(SupabaseChatRepository(client)),
      chatReadStoreProvider.overrideWithValue(PrefsChatReadStore()),
      bugReportRepositoryProvider
          .overrideWithValue(SupabaseBugReportRepository(client)),
      comicRepositoryProvider.overrideWithValue(SupabaseComicRepository(client)),
      reviewRepositoryProvider
          .overrideWithValue(SupabaseReviewRepository(client)),
      readingStatsRepositoryProvider.overrideWithValue(stats),
      socialRepositoryProvider
          .overrideWithValue(SupabaseSocialRepository(client)),
      readingPresenceProvider.overrideWithValue(
        ReadingPresence(
          supabasePresenceJoin(client),
          onMinute: () => unawaited(stats.addMinute()),
        ),
      ),
      downloadStoreProvider.overrideWithValue(
        FileDownloadStore(getApplicationDocumentsDirectory),
      ),
      sourceStoreProvider.overrideWithValue(FileSourceStore()),
      supabaseUrlProvider.overrideWithValue(config.supabaseUrl),
    ],
    child: const RisuuMikApp(),
  ));
}
