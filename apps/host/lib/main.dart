import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/bootstrap.dart';
import 'src/app/providers.dart';
import 'src/ui/host_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = await createRuntime();
  // A stray error in one feature must not take the remote connection down.
  PlatformDispatcher.instance.onError = (error, stack) {
    runtime.log.error('uncaught', error);
    return true;
  };
  await runtime.start();
  runApp(
    ProviderScope(overrides: [runtimeProvider.overrideWithValue(runtime)], child: const HostApp()),
  );
}
