// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:io';

final List<String> _lines = [];
int _failures = 0;

void note(String text) {
  _lines.add(text);
  print(text);
}

void check(String name, bool ok, [String detail = '']) {
  if (!ok) _failures++;
  note('${ok ? 'ok  ' : 'FAIL'}  $name${detail.isEmpty ? '' : '  ($detail)'}');
}

/// Runs [body], writes the report to the file in ARD_CHECK_OUT and ends the program.
Future<void> runChecks(
  Future<void> Function(Directory folder) body, {
  Duration limit = const Duration(minutes: 3),
}) async {
  final folder = Directory.systemTemp.createTempSync('ard-check-');
  try {
    await body(folder).timeout(limit);
  } on Object catch (error, stack) {
    check('finished', false, '$error\n$stack');
  }
  note(_failures == 0 ? 'RESULT ok' : 'RESULT $_failures failed');
  final output = Platform.environment['ARD_CHECK_OUT'];
  if (output != null) File(output).writeAsStringSync('${_lines.join('\n')}\n');
  folder.deleteSync(recursive: true);
  exit(_failures == 0 ? 0 : 1);
}
