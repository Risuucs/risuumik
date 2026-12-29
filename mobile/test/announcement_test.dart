import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/announcement/announcement_rules.dart';

import 'fakes.dart';

void main() {
  testWidgets('popup pengumuman muncul sekali per buka app dan membuka tab Ulasan',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        showAnnouncement: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('announcement-dialog')), findsOneWidget);
    expect(find.text(kAnnouncementMessage1), findsOneWidget);
    expect(find.text(kAnnouncementMessage2), findsOneWidget);

    await tester.tap(find.byKey(const Key('announcement-ke-ulasan')));
    await tester.pumpAndSettle();

    expect(find.text('Total Unduhan'), findsOneWidget);
    expect(find.byKey(const Key('announcement-dialog')), findsNothing);
  });

  testWidgets('tombol Mengerti menutup popup dan tidak muncul lagi saat pindah tab',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        showAnnouncement: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('announcement-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('announcement-mengerti')));
    await tester.pumpAndSettle();

    await bukaTab(tester, 'Profil');
    await bukaTab(tester, 'Beranda');
    expect(find.byKey(const Key('announcement-dialog')), findsNothing);
  });
}
