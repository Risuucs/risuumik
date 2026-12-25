import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'net/doh_resolver.dart';
import 'net/source_http.dart';

/// Pilihan DoH. Penyimpanannya menyusul bersama Pengaturan Sumber.
class DohModeController extends Notifier<DohMode> {
  @override
  DohMode build() => DohMode.cloudflare;

  void select(DohMode mode) => state = mode;
}

final dohModeProvider =
    NotifierProvider<DohModeController, DohMode>(DohModeController.new);

final dohResolverProvider = Provider<DohResolver>(
  (ref) => DohResolver(mode: () => ref.read(dohModeProvider)),
);

final sourceHttpProvider = Provider<SourceHttp>(
  (ref) => DioSourceHttp(ref.watch(dohResolverProvider)),
);
