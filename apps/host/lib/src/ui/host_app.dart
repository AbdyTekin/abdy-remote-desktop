import 'dart:async';

import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../app/providers.dart';
import '../core/host_config.dart';
import 'app_shell.dart';

class HostApp extends ConsumerWidget {
  const HostApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(configProvider.select((config) => config.appearance));
    // The locale depends on this setting, but only the runtime knows the system language.
    ref.watch(configProvider.select((config) => config.language));
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => L10n.of(context).appName,
      locale: ref.watch(runtimeProvider).locale,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      theme: _hostTheme(Brightness.light),
      darkTheme: _hostTheme(Brightness.dark),
      themeMode: switch (appearance) {
        AppearanceChoice.system => ThemeMode.system,
        AppearanceChoice.light => ThemeMode.light,
        AppearanceChoice.dark => ThemeMode.dark,
      },
      builder: (context, child) => _FrameColor(child: child!),
      home: const AppShell(),
    );
  }
}

/// The shared theme with desktop sizes: a mouse needs smaller targets than a finger.
ThemeData _hostTheme(Brightness brightness) {
  final base = ardTheme(brightness);
  final scheme = base.colorScheme;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const padding = EdgeInsets.symmetric(horizontal: 18, vertical: 14);
  return base.copyWith(
    visualDensity: VisualDensity.compact,
    splashFactory: NoSplash.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape, padding: padding),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: padding,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: shape)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      helperMaxLines: 2,
      errorMaxLines: 2,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 500)),
  );
}

/// Keeps the native title bar in the color of the page.
class _FrameColor extends ConsumerWidget {
  const _FrameColor({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    unawaited(ref.read(runtimeProvider).shell.setDarkFrame(dark: dark));
    return child;
  }
}
