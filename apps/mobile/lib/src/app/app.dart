import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/lock/lock_gate.dart';
import 'coordinator.dart';
import 'providers.dart';
import 'router.dart';
import 'texts.dart';
import 'theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});

class ArdApp extends ConsumerWidget {
  const ArdApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.language));
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appName,
      theme: mobileTheme(Brightness.light),
      darkTheme: mobileTheme(Brightness.dark),
      themeMode: theme,
      locale: localeOf(language),
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: L10n.localizationsDelegates,
      // Without this, a phone in a third language would get Turkish, the first entry.
      localeListResolutionCallback: (locales, _) =>
          Locale(locales?.firstOrNull?.languageCode == 'tr' ? 'tr' : 'en'),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: AppCoordinator(child: LockGate(child: child!)),
        );
      },
    );
  }
}
