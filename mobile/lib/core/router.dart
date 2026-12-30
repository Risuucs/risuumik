import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/comic/comic_detail_screen.dart';
import '../features/comic/reader_screen.dart';
import '../features/community/community_screen.dart';
import '../features/explore/explore_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/pet/pet_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/report/report_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/social/public_profile_screen.dart';
import '../sources/ui/import_screen.dart';
import '../sources/ui/source_settings_screen.dart';
import '../sources/ui/source_test_screen.dart';
import 'shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    redirect: (context, state) {
      final uri = state.uri;
      if (uri.scheme == 'risuumik' && uri.host == 'install-ext') {
        final rawUrl = uri.queryParameters['url'] ?? '';
        return Uri(
          path: '/pengaturan/sumber/impor',
          queryParameters: {'url': rawUrl},
        ).toString();
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/masuk',
        builder: (context, state) => LoginScreen(
          resetSuccess: state.uri.queryParameters['reset'] == 'berhasil',
        ),
      ),
      GoRoute(
        path: '/lupa-sandi',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminScreen(),
      ),
      GoRoute(path: '/chat', builder: (context, state) => const ChatScreen()),
      GoRoute(
        path: '/riwayat',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/u/:nomor',
        builder: (context, state) =>
            PublicProfileScreen(number: state.pathParameters['nomor']!),
      ),
      GoRoute(
        path: '/baca/:sourceId/:slug/:chapter',
        // Kunci per chapter supaya state halaman tidak terbawa.
        builder: (context, state) => ReaderScreen(
          key: ValueKey(state.uri.toString()),
          sourceId: state.pathParameters['sourceId']!,
          slug: state.pathParameters['slug']!,
          chapterSlug: state.pathParameters['chapter']!,
        ),
      ),
      GoRoute(
        path: '/komik/:sourceId/:slug',
        builder: (context, state) => ComicDetailScreen(
          sourceId: state.pathParameters['sourceId']!,
          slug: state.pathParameters['slug']!,
        ),
      ),
      GoRoute(
          path: '/daftar', builder: (context, state) => const RegisterScreen()),
      GoRoute(
        path: '/pengaturan',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
              path: 'lapor',
              builder: (context, state) => const ReportScreen()),
          GoRoute(
            path: 'sumber',
            builder: (context, state) => const SourceSettingsScreen(),
            routes: [
              GoRoute(
                path: 'impor',
                builder: (context, state) => ImportScreen(
                  initialUrl: state.uri.queryParameters['url'],
                ),
              ),
              GoRoute(
                path: 'cari',
                builder: (context, state) => const SourceTestScreen(),
              ),
              GoRoute(
                path: 'uji/:id',
                builder: (context, state) => SourceTestScreen(
                  sourceId: state.pathParameters['id'],
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
          path: '/profil/kelola',
          builder: (context, state) => const EditProfileScreen()),
      GoRoute(
          path: '/profil/pet',
          builder: (context, state) => const PetScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          _branch('/', const HomeScreen()),
          _branch('/explore', const ExploreScreen()),
          _branch('/koleksi', const LibraryScreen()),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/komunitas',
                builder: (context, state) => CommunityScreen(
                  initialTab: state.uri.queryParameters['tab'],
                ),
              ),
            ],
          ),
          _branch('/profil', const ProfileScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
      routes: [GoRoute(path: path, builder: (context, state) => screen)],
    );
