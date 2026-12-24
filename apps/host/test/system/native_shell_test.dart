import 'package:ard_host/src/system/native_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('ard/shell');

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('an indicator that the runner could not show is an error', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'pill_failed'),
    );
    await expectLater(
      ChannelNativeShell().showPill(text: 'x', button: 'y', screen: true),
      throwsA(isA<PlatformException>()),
    );
  });

  test('events of the runner arrive', () async {
    final shell = ChannelNativeShell();
    final event = shell.events.first;
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('networkChanged', '')),
      (_) {},
    );
    expect(await event, ShellEvent.networkChanged);
  });
}
