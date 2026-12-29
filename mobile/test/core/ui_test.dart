import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/empty_state.dart';
import 'package:risuumik/core/theme.dart';
import 'package:risuumik/core/ui/pressable.dart';
import 'package:risuumik/core/ui/skeleton.dart';
import 'package:risuumik/core/ui/user_avatar.dart';

Widget _app(Widget child, {bool still = false}) => MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: Scaffold(body: child),
        ),
      ),
    );

double _scale(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

void main() {
  test('token tema sama dengan web', () {
    final theme = buildTheme();
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B0F17));
    expect(AppColors.card, const Color(0xFF111827));
    expect(AppColors.cardRaised, const Color(0xFF1A2332));
    expect(theme.textTheme.bodyMedium?.fontFamily, kFontFamily);
  });

  testWidgets('skeleton diam bila animasi dimatikan', (tester) async {
    await tester.pumpWidget(_app(const SkeletonList(rows: 2), still: true));
    await tester.pumpAndSettle();
    expect(find.byType(Skeleton), findsNWidgets(6));
  });

  testWidgets('skeleton muat di area sempit tanpa overflow', (tester) async {
    await tester.pumpWidget(_app(
      const SizedBox(height: 100, child: SkeletonList()),
      still: true,
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('avatar tanpa URL memakai huruf awal', (tester) async {
    await tester.pumpWidget(_app(const Row(
      children: [UserAvatar(name: ' risu'), UserAvatar(name: '  ')],
    )));
    expect(find.text('R'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('empty state menjalankan aksinya', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(EmptyState(
      icon: Icons.search,
      message: 'Kosong',
      actionLabel: 'Coba lagi',
      onAction: () => taps++,
    )));
    await tester.tap(find.text('Coba lagi'));
    expect(taps, 1);
  });

  testWidgets('efek tekan lepas saat diangkat atau digeser', (tester) async {
    await tester.pumpWidget(_app(const Center(
      child: Pressable(child: SizedBox.square(dimension: 100)),
    )));
    final center = tester.getCenter(find.byType(Pressable));

    var touch = await tester.startGesture(center);
    await tester.pump();
    expect(_scale(tester), 0.97);
    await touch.up();
    await tester.pump();
    expect(_scale(tester), 1);

    touch = await tester.startGesture(center);
    await touch.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(_scale(tester), 1);
    await touch.up();
  });
}
