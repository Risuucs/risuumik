import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/clock.dart';

void main() {
  testWidgets('waktu dibaca ulang saat app kembali ke depan', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final awal = container.read(nowProvider);
    expect(identical(container.read(nowProvider), awal), isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    expect(identical(container.read(nowProvider), awal), isFalse);
  });
}
