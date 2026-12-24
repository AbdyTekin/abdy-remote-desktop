import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/l10n.dart';
import '../data/app_settings.dart';
import '../services/transfer_manager.dart';

export '../../l10n/generated/l10n.dart';

extension L10nContext on BuildContext {
  L10n get l10n => L10n.of(this);
}

/// The language to use, or null to follow the phone.
Locale? localeOf(AppLanguage language) => switch (language) {
  AppLanguage.system => null,
  AppLanguage.tr => const Locale('tr'),
  AppLanguage.en => const Locale('en'),
};

/// Texts for places without a widget tree, such as notifications. A phone in any other
/// language gets English there, as it does in the app.
L10n l10nFor(AppLanguage language) {
  final locale = localeOf(language) ?? WidgetsBinding.instance.platformDispatcher.locale;
  return lookupL10n(Locale(locale.languageCode == 'tr' ? 'tr' : 'en'));
}

class LocalizedTransferTexts implements TransferTexts {
  LocalizedTransferTexts(AppLanguage language) : _l10n = l10nFor(language);

  final L10n _l10n;

  @override
  String title(ActiveTransfer transfer, int remaining) =>
      remaining == 0 ? transfer.name : _l10n.transferNotificationMore(transfer.name, remaining);

  @override
  String progress(ActiveTransfer transfer) => transfer.isRunning
      ? formatProgress(_l10n, transfer.bytes, transfer.size)
      : _l10n.transferConnecting;

  @override
  String doneTitle({required int succeeded, required int failed}) =>
      failed == 0 ? _l10n.transferDoneTitle : _l10n.transferFailedTitle;

  @override
  String doneText({required int succeeded, required int failed}) => failed == 0
      ? _l10n.transferDoneText(succeeded)
      : _l10n.transferFailedText(failed, succeeded + failed);
}

const List<String> _units = ['B', 'KB', 'MB', 'GB', 'TB'];

/// 1536 becomes "1,5 KB" in Turkish and "1.5 KB" in English. The unit steps are 1024, the
/// same as in Windows Explorer, so both sides show the same number.
String formatBytes(L10n l10n, int bytes) {
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < _units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = unit == 0 || value >= 100 ? 0 : 1;
  final number = NumberFormat.decimalPatternDigits(locale: l10n.localeName, decimalDigits: digits);
  return '${number.format(value)} ${_units[unit]}';
}

String formatProgress(L10n l10n, int bytes, int size) =>
    '${formatBytes(l10n, bytes)} / ${formatBytes(l10n, size)}';

/// "%82" in Turkish, "82%" in English.
String formatPercent(L10n l10n, double fraction) =>
    NumberFormat.percentPattern(l10n.localeName).format(fraction.clamp(0, 1));

/// Sensitivities are factors around 1 and may exceed 100%.
String formatFactor(L10n l10n, double factor) =>
    NumberFormat.percentPattern(l10n.localeName).format(factor);

String formatDuration(L10n l10n, Duration duration) {
  if (duration.inMinutes < 1) return l10n.durationSeconds(duration.inSeconds);
  if (duration.inHours < 1) return l10n.durationMinutes(duration.inMinutes);
  if (duration.inDays < 1) {
    return l10n.durationHours(duration.inHours, duration.inMinutes.remainder(60));
  }
  return l10n.durationDays(duration.inDays, duration.inHours.remainder(24));
}

/// How long ago something was, as short as possible: it sits on a card.
String formatAgo(L10n l10n, DateTime time, {DateTime? now}) {
  final passed = (now ?? DateTime.now()).difference(time);
  if (passed.inMinutes < 1) return l10n.agoNow;
  if (passed.inHours < 1) return l10n.agoMinutes(passed.inMinutes);
  if (passed.inDays < 1) return l10n.agoHours(passed.inHours);
  if (passed.inDays < 7) return l10n.agoDays(passed.inDays);
  return DateFormat.yMMMd(l10n.localeName).format(time);
}

String formatDateTime(L10n l10n, DateTime time) =>
    DateFormat.MMMd(l10n.localeName).add_Hm().format(time);
