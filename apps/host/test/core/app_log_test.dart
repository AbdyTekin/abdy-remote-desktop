import 'package:ard_host/src/core/app_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an error is recorded by its type, because its message can quote user data', () {
    final log = AppLog()..error('file', const FormatException('Parola123', 'Parola123'));
    expect(log.entries.single.code, 'error FormatException');
  });

  test('keeps only the newest entries', () {
    final log = AppLog(capacity: 3);
    for (var i = 0; i < 5; i++) {
      log.add('a', '$i');
    }
    expect(log.entries.map((entry) => entry.code), ['2', '3', '4']);
  });
}
