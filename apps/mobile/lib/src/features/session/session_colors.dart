import 'package:ard_ui/ard_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A session is always dark, like a video player: the desktop is the brightest thing on the
/// screen, whatever theme the rest of the app has.
abstract final class SessionColors {
  static const Color background = Color(0xFF0D1413);
  static const Color surface = Color(0xFF1B2826);
  static const Color raised = ArdColors.inkRaised;
  static const Color line = Color(0xFF33443F);
  static const Color text = ArdColors.paper;
  static const Color soft = ArdColors.softOnInk;
  static const Color accent = ArdColors.tealLight;
  static const Color onAccent = ArdColors.ink;
  static const Color warm = ArdColors.hotLight;
}
