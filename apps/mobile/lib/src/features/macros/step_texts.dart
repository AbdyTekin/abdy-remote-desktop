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
  MacroOpenLink() => Icons.language,
  MacroClaudeChat() => Icons.code,
};

String stepKind(L10n l10n, MacroStep step) => switch (step) {
  MacroKeys() => l10n.stepKeys,
  MacroText() => l10n.stepText,
  MacroDelay() => l10n.stepDelay,
  MacroOpenApp() => l10n.stepApp,
  MacroMedia() => l10n.stepMedia,
  MacroOpenLink() => l10n.stepLink,
  MacroClaudeChat() => l10n.stepClaude,
};

/// One line that says what a step does.
String stepSummary(L10n l10n, MacroStep step, List<AllowedApp> apps) => switch (step) {
  MacroKeys(:final keys) => comboLabel(keys),
  MacroText(:final text) => '“${visibleText(text)}”',
  MacroDelay(:final milliseconds) => l10n.delaySeconds(
    NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 1,
    ).format(milliseconds / 1000),
  ),
  MacroOpenApp(:final appId) => _appName(l10n, appId, apps),
  // The whole address, because a macro from the server has to be judged by it.
  MacroOpenLink(:final appId, :final url) => '${_appName(l10n, appId, apps)}: ${visibleText(url)}',
  MacroClaudeChat(prompt: '') => l10n.claudeEmpty,
  MacroClaudeChat(:final prompt, :final send) => '“${visibleText(prompt)}”${send ? ' ↵' : ''}',
  MacroMedia(:final action) => mediaLabel(l10n, action),
};

String _appName(L10n l10n, String id, List<AllowedApp> apps) =>
    apps.where((app) => app.id == id).firstOrNull?.name ?? l10n.unknownApp;

/// Short name of a site, for example "github.com".
String siteName(String url) {
  final host = parseWebLink(url)?.host ?? url;
  return host.startsWith('www.') ? host.substring(4) : host;
}

final RegExp _invisible = RegExp(
  r'[\x00-\x1f\x7f-\x9f\u00ad\u061c\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff]',
);

/// Makes characters visible that would otherwise hide what a macro types: line breaks, which
/// press Enter, and marks that turn or hide the text around them.
String visibleText(String text) => text.replaceAllMapped(_invisible, (match) {
  final code = match[0]!.codeUnitAt(0);
  return switch (code) {
    0x0A => '↵',
    0x09 => '⇥',
    _ => '[U+${code.toRadixString(16).toUpperCase().padLeft(4, '0')}]',
  };
});
