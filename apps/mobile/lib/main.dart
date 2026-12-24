import 'dart:async';

import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/widgets.dart';

import 'src/app/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Not awaited: the first screen doesn't need it, and a session waits long enough.
  unawaited(initializeWebRtc());
  await bootstrap();
}
