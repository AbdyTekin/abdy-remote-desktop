import 'package:flutter/widgets.dart';

/// Whether the app is in front and has the user's attention. The state is unknown until
/// Android has reported it for the first time, which happens as the app opens.
bool get isAppResumed => switch (WidgetsBinding.instance.lifecycleState) {
  null || AppLifecycleState.resumed => true,
  _ => false,
};
