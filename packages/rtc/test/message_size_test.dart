import 'dart:convert';

import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('counts the bytes that UTF-8 needs', () {
    for (final text in ['', 'abc', 'ğüşıİöç', '€漢字', '🙂a🙂', 'x\u007f\u0080\u07ff\u0800\uffff']) {
      expect(utf8Length(text), utf8.encode(text).length, reason: text);
    }
  });
}
