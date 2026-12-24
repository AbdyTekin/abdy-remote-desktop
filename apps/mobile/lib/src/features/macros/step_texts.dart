import 'package:ard_protocol/ard_protocol.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import 'macro_visuals.dart';

IconData stepIcon(MacroStep step) => switch (step) {
  MacroKeys() => Icons.keyboard_outlined,
  MacroText() => Icons.text_fields,
  MacroDelay() => Icons.hourglass_empty,
  MacroOpenApp() => Icons.open_in_new,
  MacroMedia() => Icons.music_note_outlined,
};

String stepKind(L10n l10n, MacroStep step) => switch (step) {
  MacroKeys() => l10n.stepKeys,
  MacroText() => l10n.stepText,
  MacroDelay() => l10n.stepDelay,
  MacroOpenApp() => l10n.stepApp,
  MacroMedia() => l10n.stepMedia,
};

/// One line that says what a step does.
String stepSummary(L10n l10n, MacroStep step, List<AllowedApp> apps) => switch (step) {
  MacroKeys(:final keys) => comboLabel(keys),
  MacroText(:final text) => '“$text”',
  MacroDelay(:final milliseconds) => l10n.delaySeconds(
    NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 1,
    ).format(milliseconds / 1000),
  ),
  MacroOpenApp(:final appId) =>
    apps.where((app) => app.id == appId).firstOrNull?.name ?? l10n.unknownApp,
  MacroMedia(:final action) => mediaLabel(l10n, action),
};
