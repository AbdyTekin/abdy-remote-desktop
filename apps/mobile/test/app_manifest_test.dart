import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What other apps can reach. Runs without a device, so it reads the source.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('Flutter does not open pages from intents', () {
    final activity = RegExp(
      r'<activity\s+android:name="\.MainActivity".*?</activity>',
      dotAll: true,
    ).firstMatch(manifest)![0]!;
    expect(activity, matches(RegExp(r'"flutter_deeplinking_enabled"\s+android:value="false"')));
  });

  test('only three components are exported', () {
    final exported = [
      for (final tag in RegExp(
        r'<(activity|service|receiver|provider)\s[^>]*>',
      ).allMatches(manifest))
        if (tag[0]!.contains('android:exported="true"'))
          RegExp('android:name="([^"]*)"').firstMatch(tag[0]!)![1],
    ];
    expect(exported, ['.MainActivity', '.ShareActivity', '.StatusWidget']);
  });
}
