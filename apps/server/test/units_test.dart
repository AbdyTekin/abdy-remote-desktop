import 'dart:io';

import 'package:ard_server/ard_server.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  group('config', () {
    test('has defaults that expose nothing extra', () {
      final config = ServerConfig.fromEnvironment(const {'WAKE_BROADCAST': '', 'PORT': ''});
      expect(config.port, 8080);
      expect(config.trustProxy, isFalse);
      expect(config.wakeTargets, isEmpty);
      expect(config.database.host, 'localhost');
    });

    test('reads parts, with the password from a file', () {
      final config = ServerConfig.fromEnvironment(const {
        'DATABASE_HOST': 'db',
        'DATABASE_PORT': '6000',
        'DATABASE_NAME': 'n',
        'DATABASE_USER': 'u',
        'DATABASE_PASSWORD': 'ignored',
        'DATABASE_PASSWORD_FILE': '/run/secrets/db',
        'LOG_LEVEL': 'Warning',
        'TRUST_PROXY': 'true',
        'WAKE_BROADCAST': '192.168.1.255, 10.0.0.255:7',
      }, readFile: (path) => path == '/run/secrets/db' ? 'from-file\n' : '');
      expect(config.database.host, 'db');
      expect(config.database.port, 6000);
      expect(config.database.password, 'from-file');
      expect(config.logLevel, LogLevel.warning);
      expect(config.trustProxy, isTrue);
      expect(config.wakeTargets.map((target) => target.port), [9, 7]);
    });

    test('reads a URL with encoded characters', () {
      final config = ServerConfig.fromEnvironment(const {
        'DATABASE_URL': 'postgresql://us%40er:p%3Aa%2Fss@db.local/name?sslmode=require',
      });
      expect(config.database.username, 'us@er');
      expect(config.database.password, 'p:a/ss');
      expect(config.database.port, 5432);
      expect(config.databaseSsl, SslMode.require);
    });

    test('names the bad variable without repeating its value', () {
      for (final (name, value) in [
        ('DATABASE_URL', 'mysql://secret'),
        ('PORT', 'secret'),
        ('LOG_LEVEL', 'secret'),
        ('WAKE_BROADCAST', 'secret'),
        ('TRUST_PROXY', 'secret'),
      ]) {
        expect(
          () => ServerConfig.fromEnvironment({name: value}),
          throwsA(
            isA<ConfigException>()
                .having((error) => error.message, 'message', contains(name))
                .having((error) => error.message, 'message', isNot(contains('secret'))),
          ),
        );
      }
    });
  });

  test('a token bucket allows a burst and then the average rate', () {
    final clock = FakeClock();
    final bucket = TokenBucket(capacity: 3, refillPerSecond: 2, clock: clock.call);
    expect([for (var i = 0; i < 4; i++) bucket.tryTake()], [true, true, true, false]);
    clock.advance(const Duration(milliseconds: 500));
    expect([bucket.tryTake(), bucket.tryTake()], [true, false]);
    clock.advance(const Duration(hours: -1));
    expect(bucket.tryTake(), isFalse);
    clock.advance(const Duration(hours: 2));
    expect([for (var i = 0; i < 4; i++) bucket.tryTake()], [true, true, true, false]);
  });

  test('the log cleans types, shortens IDs and hides error messages', () {
    final lines = <String>[];
    Logger(write: lines.add)
      ..debug('hidden')
      ..failure('failed', const FormatException('secret value'));
    expect(lines, hasLength(1));
    expect(lines.single, contains('FormatException'));
    expect(lines.single, isNot(contains('secret')));
    expect(shortId('abcdefghijkl'), 'abcdef');
    expect(safeType('x\n{"a":1}${'y' * 100}'), hasLength(32));
    expect(safeType('a\nb'), 'a?b');
  });

  test('the forwarded address counts only behind the proxy', () {
    final remote = InternetAddress('172.18.0.2');
    String address(String? header, {required bool trust}) =>
        clientAddress(remote: remote, forwardedFor: header, trustProxy: trust);
    expect(address('100.64.0.7', trust: true), '100.64.0.7');
    expect(address('1.1.1.1, 100.64.0.7', trust: true), '100.64.0.7');
    expect(address('100.64.0.7', trust: false), '172.18.0.2');
    expect(address('nonsense', trust: true), '172.18.0.2');
    expect(address(null, trust: true), '172.18.0.2');
  });

  group('wake', () {
    test('a magic packet is 6 x FF and 16 x the address', () {
      final packet = magicPacket('02:0A:FF:00:00:01');
      expect(packet, hasLength(102));
      expect(packet.take(6), everyElement(0xFF));
      expect(packet.sublist(96), [2, 10, 255, 0, 0, 1]);
      expect(() => magicPacket('02:0A'), throwsArgumentError);
    });

    test('packets reach the configured target', () async {
      final receiver = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(receiver.close);
      final arrived = receiver
          .where((event) => event == RawSocketEvent.read)
          .map((_) => receiver.receive())
          .firstWhere((datagram) => datagram != null);
      final target = WakeTarget.tryParse('127.0.0.1:${receiver.port}')!;
      await UdpWakeSender([target]).wake(['02:00:00:00:00:01']);
      expect((await arrived)!.data, magicPacket('02:00:00:00:00:01'));
    });

    test('bad targets are refused', () {
      for (final text in ['', 'x', '::1', '1.2.3.4:0', '1.2.3.4:99999', '1.2.3.4:5:6']) {
        expect(WakeTarget.tryParse(text), isNull, reason: text);
      }
    });
  });
}
