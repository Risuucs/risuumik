import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers.dart';

/// Panggil di `build`. Keluar atau ganti akun: tinggalkan layar akun lama.
void leaveOnAccountChange(BuildContext context, WidgetRef ref) {
  ref.listen(userIdProvider, (previous, next) {
    final old = previous?.value;
    if (old != null && next.value != old) context.go('/profil');
  });
}
