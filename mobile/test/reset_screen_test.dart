import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/auth/reset_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

Future<void> _bukaLupaSandi(
  WidgetTester tester,
  FakePasswordResetRepository resetRepo,
) async {
  await tester.pumpWidget(
    buildTestApp(
      FakeAuthRepository(),
      FakeProfileRepository(),
      resetRepo: resetRepo,
    ),
  );
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('lupa-sandi')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('alur 3 langkah lupa kata sandi sukses sampai kembali ke Masuk',
      (tester) async {
    final resetRepo = FakePasswordResetRepository();
    await _bukaLupaSandi(tester, resetRepo);

    expect(find.text('Langkah 1 dari 3'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('reset-email')), 'a@b.co');
    await tester.tap(find.byKey(const Key('reset-kirim')));
    await tester.pumpAndSettle();

    expect(resetRepo.sendCalls, ['a@b.co']);
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);
    expect(find.text(kResetNeutralMessage), findsOneWidget);
    expect(find.text('Kirim ulang kode (60 dtk)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reset-otp')), '12-34 56');
    await tester.tap(find.byKey(const Key('reset-verifikasi')));
    await tester.pumpAndSettle();

    expect(resetRepo.verifyCalls, [(email: 'a@b.co', token: '123456')]);
    expect(find.text('Langkah 3 dari 3'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reset-password')), 'rahasia1');
    await tester.enterText(find.byKey(const Key('reset-repeat')), 'rahasia1');
    await tester.tap(find.byKey(const Key('reset-simpan')));
    await tester.pumpAndSettle();

    expect(resetRepo.updateCalls, ['rahasia1']);
    expect(resetRepo.signOutGlobalCalls, 1);
    expect(
      find.text(
        'Kata sandi berhasil diubah. Silakan masuk dengan kata sandi baru.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sesi pemulihan kedaluwarsa mengembalikan ke langkah email',
      (tester) async {
    final resetRepo = FakePasswordResetRepository()
      ..updateError = const AuthException('expired', statusCode: '401');
    await _bukaLupaSandi(tester, resetRepo);

    await tester.enterText(find.byKey(const Key('reset-email')), 'a@b.co');
    await tester.tap(find.byKey(const Key('reset-kirim')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('reset-otp')), '123456');
    await tester.tap(find.byKey(const Key('reset-verifikasi')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('reset-password')), 'rahasia1');
    await tester.enterText(find.byKey(const Key('reset-repeat')), 'rahasia1');
    await tester.tap(find.byKey(const Key('reset-simpan')));
    await tester.pumpAndSettle();

    expect(find.text('Langkah 1 dari 3'), findsOneWidget);
    expect(
      find.text('Sesi verifikasi berakhir. Minta kode baru.'),
      findsOneWidget,
    );
  });
}
