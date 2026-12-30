import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/update/update_checker.dart';

class _FakeUpdateRepository implements UpdateRepository {
  _FakeUpdateRepository(this.release);

  final AppReleaseInfo? release;
  int calls = 0;

  @override
  Future<AppReleaseInfo?> fetchLatestRelease() async {
    calls++;
    return release;
  }
}

void main() {
  test('isNewerVersion membandingkan semver dan build number', () {
    expect(isNewerVersion('1.4.1', '1.4.0'), isTrue);
    expect(isNewerVersion('1.4.1', '1.4.1'), isFalse);
    expect(isNewerVersion('1.4.1', '1.5.0'), isFalse);

    expect(isNewerVersion('1.4.1+5', '1.4.0+4'), isTrue);
    expect(isNewerVersion('1.4.1+5', '1.4.1+4'), isTrue);
    expect(isNewerVersion('1.4.1+4', '1.4.1+5'), isFalse);
    expect(isNewerVersion('v1.5.0', '1.4.1+5'), isTrue);
    expect(isNewerVersion('invalid', '1.4.1+5'), isFalse);
    expect(isNewerVersion('1.4.2', 'invalid'), isFalse);
  });

  test('resolveUpdateUrl memilih endpoint download atau halaman tentang', () {
    expect(
      resolveUpdateUrl(const AppReleaseInfo(
        version: '1.4.2+6',
        apkUniversalUrl: 'https://risuumik.my.id/file.apk',
      )),
      kUpdateDownloadUrl,
    );
    expect(
      resolveUpdateUrl(const AppReleaseInfo(version: '1.4.2+6')),
      kUpdateFallbackUrl,
    );
  });

  testWidgets('popup Update Tersedia tampil sekali per sesi untuk versi baru',
      (tester) async {
    final repo = _FakeUpdateRepository(
      const AppReleaseInfo(
        version: '9.9.9+99',
        changelog: 'Perbaikan bug penting.',
        apkUniversalUrl: 'https://risuumik.my.id/risuumik.apk',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () => maybeShowUpdateDialog(context, ref),
                child: const Text('Cek'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cek'));
    await tester.pumpAndSettle();

    expect(find.text('Update Tersedia'), findsOneWidget);
    expect(find.text('Perbaikan bug penting.'), findsOneWidget);
    expect(find.text('Update Sekarang'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
    expect(repo.calls, 1);

    await tester.tap(find.byKey(const Key('update-later-button')));
    await tester.pumpAndSettle();
    expect(find.text('Update Tersedia'), findsNothing);

    // Panggilan kedua dalam sesi yang sama tidak memunculkan dialog ulang.
    await tester.tap(find.text('Cek'));
    await tester.pumpAndSettle();
    expect(find.text('Update Tersedia'), findsNothing);
    expect(repo.calls, 1);
  });
}
