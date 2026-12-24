/// Theme shared by the mobile client and the Windows host.
library;

import 'package:material_ui/material_ui.dart';

/// Colors of the project's visual identity, the same ones the presentation uses.
abstract final class ArdColors {
  static const ink = Color(0xFF16211F);
  static const inkRaised = Color(0xFF24332F);
  static const paper = Color(0xFFF3F5F0);
  static const panel = Color(0xFFE3E9E1);
  static const line = Color(0xFFB9C5BD);
  static const soft = Color(0xFF43524E);
  static const softOnInk = Color(0xFFB5C4BE);
  static const teal = Color(0xFF0F5E52);
  static const tealLight = Color(0xFF7FD1C0);
  static const hot = Color(0xFFC8401B);
  static const hotLight = Color(0xFFFF9A70);
}

const String _package = 'ard_ui';
const String _headlineFamily = 'packages/$_package/Space Grotesk';
const String _bodyFamily = 'packages/$_package/Inter';

ThemeData ardTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: ArdColors.teal, brightness: brightness).copyWith(
    primary: dark ? ArdColors.tealLight : ArdColors.teal,
    onPrimary: dark ? ArdColors.ink : ArdColors.paper,
    primaryContainer: dark ? ArdColors.teal : const Color(0xFFCFE5DF),
    onPrimaryContainer: dark ? ArdColors.paper : const Color(0xFF06342D),
    tertiary: dark ? ArdColors.hotLight : ArdColors.hot,
    onTertiary: dark ? ArdColors.ink : ArdColors.paper,
    surface: dark ? ArdColors.ink : ArdColors.paper,
    onSurface: dark ? ArdColors.paper : ArdColors.ink,
    onSurfaceVariant: dark ? ArdColors.softOnInk : ArdColors.soft,
    surfaceContainerLowest: dark ? const Color(0xFF101917) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF1B2826) : const Color(0xFFEBEFE8),
    surfaceContainer: dark ? const Color(0xFF1F2D2A) : ArdColors.panel,
    surfaceContainerHigh: dark ? ArdColors.inkRaised : const Color(0xFFDAE2D9),
    surfaceContainerHighest: dark ? const Color(0xFF2C3D39) : const Color(0xFFD1DBD2),
    outline: dark ? const Color(0xFF7D918A) : const Color(0xFF65756F),
    outlineVariant: dark ? const Color(0xFF3A4C47) : ArdColors.line,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: _bodyFamily);
  TextStyle? headline(TextStyle? style) => style?.copyWith(
    fontFamily: _headlineFamily,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );
  final text = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text.copyWith(
      displayLarge: headline(text.displayLarge),
      displayMedium: headline(text.displayMedium),
      displaySmall: headline(text.displaySmall),
      headlineLarge: headline(text.headlineLarge),
      headlineMedium: headline(text.headlineMedium),
      headlineSmall: headline(text.headlineSmall),
      titleLarge: headline(text.titleLarge),
    ),
  );
}

/// The app logo. Decorative: give it a label where it stands alone.
class ArdLogo extends StatelessWidget {
  const ArdLogo({this.size = 48, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/logo.png',
    package: _package,
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
