import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/config_error_screen.dart';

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
    anonKey: config.publishableKey,
  );
  runApp(const ProviderScope(child: RisuuMikApp()));
}
